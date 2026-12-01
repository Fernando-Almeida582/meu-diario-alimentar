#!/usr/bin/env python3
"""Inspect tracked or staged files without printing matched credentials."""
import argparse
import pathlib
import re
import subprocess
import sys


def git(*args):
    return subprocess.check_output(['git', *args])


def sensitive_path(name):
    path = pathlib.PurePosixPath(name)
    if '.example.' in path.name or path.name.endswith('.example'):
        return False
    if path.name == '.env' or path.name.startswith('.env.'):
        return True
    if path.name in {
        'firebase_options.dart', 'google-services.json', 'GoogleService-Info.plist',
        '.firebaserc', 'firebase.json', 'shorebird.yaml', 'key.properties',
        'local.properties', 'GoogleService.local.xcconfig', 'config.json',
    }:
        return True
    if path.suffix.lower() in {
        '.p12', '.pfx', '.p8', '.pem', '.key', '.jks', '.keystore',
        '.mobileprovision', '.apk', '.ipa', '.aab', '.log',
    }:
        return True
    return 'service-account' in path.name or 'service_account' in path.name


PATTERNS = [
    ('private key', re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH |ENCRYPTED )?PRIVATE KEY-----')),
    ('GitHub token', re.compile(rb'\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{30,})\b')),
    ('Google API key', re.compile(rb'\bAIza[A-Za-z0-9_-]{30,}\b')),
    ('Google access token', re.compile(rb'\bya29\.[A-Za-z0-9._-]{20,}')),
    ('AWS access key', re.compile(rb'\b(?:AKIA|ASIA)[A-Z0-9]{16}\b')),
    ('service account', re.compile(rb'"type"\s*:\s*"service_account"')),
    ('credential assignment', re.compile(
        rb'(?i)\b(?:client_secret|private_key|refresh_token|access_token|GEMINI_API_KEY|'
        rb'OPENAI_API_KEY|SHOREBIRD_TOKEN|FIREBASE_TOKEN|GITHUB_TOKEN|APPCHECK_DEBUG_TOKEN)'
        rb'[\s"\x27]*[:=][\s"\x27]*[A-Za-z0-9_./+-]{20,}')),
    ('App Check debug UUID', re.compile(
        rb'(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b')),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--all', action='store_true', help='Scan all tracked working files.')
    args = parser.parse_args()
    command = ['ls-files', '-z'] if args.all else [
        'diff', '--cached', '--name-only', '--diff-filter=ACMR', '-z',
    ]
    files = git(*command).decode().split('\0')
    findings = []
    for name in filter(None, files):
        if sensitive_path(name):
            findings.append((name, 'sensitive filename'))
            continue
        if args.all:
            data = pathlib.Path(name).read_bytes()
        else:
            data = git('show', ':' + name)
        if b'\0' in data[:8192]:
            continue
        for label, pattern in PATTERNS:
            if pattern.search(data):
                findings.append((name, label))
    for name, label in findings:
        print(f'BLOCKED {name} — {label}', file=sys.stderr)
    if findings:
        return 1
    print(f'Credential check passed for {len(list(filter(None, files)))} files.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
