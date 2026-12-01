import React, {useEffect, useState} from 'react';
import {createRoot} from 'react-dom/client';
import {Activity, CalendarDays, ChevronRight, Flame, Wheat, Droplet, LogOut, MessageCircle, Plus, Send, Target, X} from 'lucide-react';
import {createUserWithEmailAndPassword, GoogleAuthProvider, onAuthStateChanged, sendPasswordResetEmail, signInWithEmailAndPassword, signInWithPopup, signOut} from 'firebase/auth';
import {addDoc, collection, deleteDoc, deleteField, doc, limit, onSnapshot, orderBy, query, setDoc, Timestamp, updateDoc, where} from 'firebase/firestore';
import {auth, db, estimateMeal} from './firebase';
import {format, interval, nutrients, readAmounts, showDate, todayKey} from './nutrition';
import './style.css';

const metricIcons = [Flame, Activity, Wheat, Droplet];
const periods = {day:'Dia', week:'Semana', month:'Mês', custom:'Período'};
const emptyMeal = (day = todayKey()) => ({food:'', day, values:{}});
const hasValue = (entry, key) => typeof entry[key] === 'number' && !(key === 'grams' && entry.proteinUnknown);
const entryLabel = entry => entry.food || 'Consumo sem nome';

function Login() {
  const [mode, setMode] = useState('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [status, setStatus] = useState('');
  const [busy, setBusy] = useState(false);
  async function run(action) {
    setBusy(true);
    setStatus('');
    try { await action(); }
    catch (error) {
      setStatus(error.code === 'auth/invalid-credential' ? 'Confira seu e-mail e sua senha.' :
        error.code === 'auth/unauthorized-domain' ? 'Este domínio precisa ser autorizado no Firebase.' :
        'Não foi possível concluir. Confira os dados e tente novamente.');
    } finally { setBusy(false); }
  }
  return <main className="login"><form className="panel login-card" onSubmit={event => {
    event.preventDefault();
    run(() => mode === 'signup' ? createUserWithEmailAndPassword(auth,email,password) : signInWithEmailAndPassword(auth,email,password));
  }}>
    <img className="brand-icon" src="/icone.png" alt="" />
    <h1>Meu Diário Alimentar</h1>
    <p>Acesse seu diário alimentar.</p>
    <label>E-mail<input type="email" required value={email} onChange={e => setEmail(e.target.value)} autoComplete="email" /></label>
    <label>Senha<input type="password" required value={password} onChange={e => setPassword(e.target.value)} autoComplete={mode === 'signup' ? 'new-password' : 'current-password'} /></label>
    <button className="primary" disabled={busy}>{mode === 'signup' ? 'Criar conta' : 'Entrar'}</button>
    <button type="button" disabled={busy} className="outline google" onClick={() => run(() => signInWithPopup(auth,new GoogleAuthProvider()))}><img src="/google.png" alt="" /> Continuar com Google</button>
    <div className="login-links">
      <button type="button" className="text" onClick={() => setMode(mode === 'login' ? 'signup' : 'login')}>{mode === 'login' ? 'Criar conta' : 'Já tenho conta'}</button>
      <button type="button" className="text" disabled={!email || busy} onClick={() => run(async () => {
        await sendPasswordResetEmail(auth,email);
        setStatus('Se a conta existir, você receberá um e-mail para redefinir a senha.');
      })}>Recuperar senha</button>
    </div>
    {status && <p role="status">{status}</p>}
  </form></main>;
}

function Editor({item, save, remove, close}) {
  const [draft, setDraft] = useState(item);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [confirm, setConfirm] = useState(false);
  async function execute(action) {
    setBusy(true); setError('');
    try { await action(); close(); }
    catch (err) {
      setError(err.code ? 'Não foi possível salvar no Firebase. Tente novamente.' : err.message);
      setBusy(false);
    }
  }
  return <div className="overlay" onKeyDown={e => { if (e.key === 'Escape' && !busy) close(); }}>
    <form className="panel modal" role="dialog" aria-modal="true" aria-labelledby="editor-title" onSubmit={event => {
      event.preventDefault();
      execute(async () => {
        const amounts = readAmounts(draft.values, item.goal ? .01 : 0);
        if (!item.goal && !Object.keys(amounts).length) throw new Error('Informe pelo menos um valor nutricional.');
        await save(draft, amounts);
      });
    }}>
      <header><h2 id="editor-title">{item.goal ? 'Metas do período' : item.id ? 'Editar registro' : 'Registrar refeição'}</h2><button type="button" className="icon" aria-label="Fechar" onClick={close} disabled={busy}><X /></button></header>
      {!item.goal && <div className="fields">
        <label>Alimento (opcional)<input maxLength={100} autoFocus value={draft.food} onChange={e => setDraft({...draft,food:e.target.value})} /></label>
        <label>Data<input type="date" min="1900-01-01" max={todayKey()} required value={draft.day} onChange={e => setDraft({...draft,day:e.target.value})} /></label>
      </div>}
      {item.goal && <p>Preencha as metas que quiser acompanhar. Campos vazios ficam sem meta.</p>}
      <div className="fields">{nutrients.map(n => <label key={n.key}>{n.label} ({n.unit})<input inputMode="decimal" value={draft.values[n.key] ?? ''} onChange={e => setDraft({...draft,values:{...draft.values,[n.key]:e.target.value}})} /></label>)}</div>
      {error && <p role="alert">{error}</p>}
      <footer>{remove && <button className="danger text" type="button" disabled={busy} onClick={() => confirm ? execute(remove) : setConfirm(true)}>{confirm ? 'Confirmar exclusão' : 'Excluir registro'}</button>}<button className="primary" disabled={busy}>{busy ? 'Salvando…' : 'Salvar'}</button></footer>
    </form>
  </div>;
}

function useDocuments(ref) {
  const [state,setState] = useState({source:null, rows:[], error:false});
  useEffect(() => onSnapshot(ref, snapshot => setState({source:ref, rows:snapshot.docs.map(d => ({...d.data(),id:d.id})),error:false}), () => setState({source:ref,rows:[],error:true})), [ref]);
  return state.source === ref ? state : {rows:[], loading:true, error:false};
}

function Diary({user}) {
  const [tab,setTab] = useState('dashboard');
  const [period,setPeriod] = useState('day');
  const [start,setStart] = useState(todayKey);
  const [end,setEnd] = useState(todayKey);
  const [editor,setEditor] = useState(null);
  const [description,setDescription] = useState('');
  const [question,setQuestion] = useState('');
  const [pending,setPending] = useState(false);
  const [draft,setDraft] = useState(null);
  const [sessionError,setSessionError] = useState('');
  const window = interval(period,start,end < start ? start : end);
  const refs = React.useMemo(() => ({
    entries:collection(db,'users',user.uid,'entries'),
    legacy:collection(db,'users',user.uid,'goals'),
    goals:collection(db,'users',user.uid,'nutritionGoals'),
  }),[user.uid]);
  const selected = React.useMemo(() => query(refs.entries,where('day','>=',window.start),where('day','<=',window.end),orderBy('day','desc')),[refs,window.start,window.end]);
  const recent = React.useMemo(() => query(refs.entries,orderBy('loggedAt','desc'),limit(25)),[refs]);
  const entries = useDocuments(tab === 'chat' ? recent : selected);
  const legacy = useDocuments(refs.legacy);
  const goals = useDocuments(refs.goals);
  const goal = goals.rows.find(g => g.id === window.id) ?? legacy.rows.find(g => g.id === window.id);

  async function ask(event) {
    event.preventDefault();
    if (pending || draft || !description.trim()) return;
    setPending(true); setQuestion('');
    try {
      const result = await estimateMeal(description.trim());
      if (result.question) setQuestion(result.question);
      else setDraft(result);
    } catch (error) {
      setQuestion(error.code ? 'O Gemini está indisponível agora. Tente novamente ou registre manualmente.' : error.message);
    } finally { setPending(false); }
  }

  async function save(item, values) {
    if (item.goal) {
      await setDoc(doc(refs.goals,item.goal),values);
      return;
    }
    const payload = {...values,food:item.food.trim(), day:item.day, grams:values.grams ?? 0,proteinUnknown:values.grams === undefined};
    if (item.id) {
      for (const n of nutrients) if (n.key !== 'grams' && !(n.key in values)) payload[n.key] = deleteField();
      await updateDoc(doc(refs.entries,item.id),payload);
    } else {
      await addDoc(refs.entries,{...payload,loggedAt:Timestamp.now(),
        ...(item.message ? {message:item.message,estimateNote:item.estimateNote} : {})});
      if (item.message) { setDraft(null); setDescription(''); }
    }
  }

  function openEntry(entry) {
    setEditor({...entry,values:Object.fromEntries(nutrients.filter(n => hasValue(entry,n.key)).map(n => [n.key,entry[n.key]]))});
  }

  const rows = [...entries.rows].sort((a,b) => b.day.localeCompare(a.day) || (b.loggedAt?.seconds ?? 0) - (a.loggedAt?.seconds ?? 0));
  return <>
    <header className="topbar"><div className="shell topbar-inner">
      <div className="brand"><img src="/icone.png" alt="" /><strong>Meu Diário Alimentar</strong></div>
      <nav aria-label="Seções do diário">
        <button className={tab === 'dashboard' ? 'active' : ''} onClick={() => setTab('dashboard')}><Activity size={17}/> Painel</button>
        <button className={tab === 'chat' ? 'active' : ''} onClick={() => setTab('chat')}><MessageCircle size={17}/> Chat</button>
      </nav>
      <button className="icon logout" aria-label="Sair da conta" title="Sair da conta" onClick={() => signOut(auth).catch(() => setSessionError('Não foi possível sair. Tente novamente.'))}><LogOut size={19} /></button>
    </div></header>
    <main className="shell content">
      <section className="heading">
        <div><h1>{tab === 'dashboard' ? 'Painel nutricional' : 'Chat alimentar'}</h1>
          <p>{tab === 'dashboard' ? 'Acompanhe seu consumo e suas metas.' : 'Descreva sua refeição para estimar os nutrientes.'}</p></div>
        <button className="primary" onClick={() => setEditor(emptyMeal())}><Plus size={19}/> Registrar consumo</button>
      </section>
      {sessionError && <p role="alert">{sessionError}</p>}
      {tab === 'dashboard' ? <>
        <section className="panel filters" aria-label="Filtrar período">
          <div className="segments">{Object.entries(periods).map(([key,label]) => <button key={key} className={period === key ? 'selected' : ''} aria-pressed={period === key} onClick={() => setPeriod(key)}>{label}</button>)}</div>
          <div className="dates">
            <CalendarDays size={19} aria-hidden="true"/>
            <input aria-label={period === 'custom' ? 'Data inicial' : 'Data de referência'} type="date" min="1900-01-01" max={todayKey()} value={start} onChange={e => {if (e.target.value) {setStart(e.target.value);if (end < e.target.value) setEnd(e.target.value);}}} />
            {period === 'custom' && <input aria-label="Data final" type="date" min={start} max={todayKey()} value={end} onChange={e => {if (e.target.value >= start) setEnd(e.target.value);}} />}
          </div>
        </section>
        <div className="section-title"><div><h2>Consumo no período</h2><p>{showDate(window.start)}{window.end !== window.start && ` a ${showDate(window.end)}`}</p></div>
          <button className="outline" disabled={goals.loading || legacy.loading || goals.error || legacy.error} onClick={() => setEditor({goal:window.id,values:goal ?? {}})}><Target size={17}/> Editar metas</button></div>
        {(goals.error || legacy.error) && <p role="alert">Não foi possível carregar as metas.</p>}
        <div className="metrics">{nutrients.map((n,i) => {
          const Icon = metricIcons[i];
          const values = rows.filter(entry => hasValue(entry,n.key));
          const total = values.reduce((sum,entry) => sum + Math.round(entry[n.key] * 100),0) / 100;
          const target = goal?.[n.key];
          const available = !entries.loading && !entries.error && (!rows.length || values.length > 0);
          return <article className="panel metric" key={n.key}>
            <span className={`metric-icon ${n.color}`}><Icon size={21}/></span><h3>{n.label}</h3>
            <strong>{available ? <>{format.format(total)} <small>{n.unit}</small></> : '—'}</strong>
            {target > 0 && available && <><progress aria-label={`Progresso de ${n.label}`} value={Math.min(total,target)} max={target}/><p>Meta de {format.format(target)} {n.unit}</p></>}
            {target > 0 && !available && <p>Meta de {format.format(target)} {n.unit}</p>}
            {!target && <p>Sem meta</p>}
          </article>;
        })}</div>
        <section className="panel records"><h2>Registros</h2>
          {entries.error ? <p role="alert">Não foi possível carregar os registros.</p> :
            entries.loading ? <p>Carregando registros…</p> :
            rows.length ? rows.map(entry => <button className="record" key={entry.id} onClick={() => openEntry(entry)}><span><strong>{entryLabel(entry)}</strong><small>{showDate(entry.day)}{nutrients.filter(n => hasValue(entry,n.key)).map(n => ` · ${format.format(entry[n.key])} ${n.unit} ${n.key === 'kcal' ? '' : n.label.toLowerCase()}`)}</small></span><ChevronRight size={19}/></button>) :
            <div className="empty"><CalendarDays size={26}/><p>Nenhum consumo neste período.</p></div>}
        </section>
      </> : <section className="panel chat">
        <div className="chat-list" aria-live="polite">
          {entries.error && <p role="alert">Não foi possível carregar os registros recentes.</p>}
          {!entries.error && !entries.loading && !entries.rows.length && <p className="bubble">Por exemplo, hoje comi 200 g de pão francês.</p>}
          {[...entries.rows].reverse().map(entry => <React.Fragment key={entry.id}>
            {entry.message && <p className="bubble mine">{entry.message}</p>}
            <button className="bubble chat-record" onClick={() => openEntry(entry)}><strong>{entryLabel(entry)}</strong><small>{showDate(entry.day)}</small><span>{nutrients.filter(n => hasValue(entry,n.key)).map(n => `${n.label} ${format.format(entry[n.key])} ${n.unit}`).join(' · ')}</span></button>
          </React.Fragment>)}
          {(pending || draft || question) && <p className="bubble mine">{draft?.message ?? description}</p>}
          {pending && <p className="bubble">Calculando a estimativa…</p>}
          {question && <p className="bubble">{question}</p>}
          {draft && <div className="bubble estimate"><strong>{draft.food}</strong><p>{draft.estimateNote}</p><ul>{nutrients.map(n => <li key={n.key}>{n.label} <strong>{format.format(Number(draft.values[n.key]))} {n.unit}</strong></li>)}</ul>
            <button className="primary" onClick={() => setEditor(draft)}>Revisar e salvar</button><button className="text" onClick={() => setDraft(null)}>Descartar</button></div>}
        </div>
        <form className="composer" onSubmit={ask}><input aria-label="Descreva a refeição" placeholder="O que você comeu?" maxLength={900} value={description} disabled={pending || !!draft} onChange={e => setDescription(e.target.value)}/><button className="primary" aria-label="Estimar com Gemini" title="Estimar com Gemini" disabled={pending || !!draft || !description.trim()}><Send size={19}/></button></form>
      </section>}
    </main>
    {editor && <Editor item={editor} save={save} remove={editor.id ? () => deleteDoc(doc(refs.entries,editor.id)) : undefined} close={() => setEditor(null)}/>}
  </>;
}

function App() {
  const [user,setUser] = useState(undefined);
  useEffect(() => onAuthStateChanged(auth,setUser),[]);
  if (user === undefined) return <p className="loading" role="status">Carregando o diário…</p>;
  return user ? <Diary key={user.uid} user={user}/> : <Login/>;
}
createRoot(document.getElementById('root')).render(<App/>);
