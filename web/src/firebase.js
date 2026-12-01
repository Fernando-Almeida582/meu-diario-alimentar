import { initializeApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';
import { initializeAppCheck, ReCaptchaEnterpriseProvider } from 'firebase/app-check';
import { getAI, getGenerativeModel, GoogleAIBackend, Schema } from 'firebase/ai';
import { dateKey, nutrients } from './nutrition';

const config = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
  appId: import.meta.env.VITE_FIREBASE_APP_ID,
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
};

const app = initializeApp(config);
const siteKey = import.meta.env.VITE_APP_CHECK_SITE_KEY;
if (import.meta.env.DEV && import.meta.env.VITE_APP_CHECK_DEBUG === 'true') {
  self.FIREBASE_APPCHECK_DEBUG_TOKEN = true;
}
if (siteKey) {
  initializeAppCheck(app, {
    provider: new ReCaptchaEnterpriseProvider(siteKey),
    isTokenAutoRefreshEnabled: true,
  });
}
export const auth = getAuth(app);
export const db = getFirestore(app);

export async function estimateMeal(description) {
  if (!siteKey) throw new Error('O Gemini na web precisa do App Check configurado. Você pode registrar a refeição manualmente.');
  const today = dateKey(new Date());
  const model = getGenerativeModel(getAI(app, {backend: new GoogleAIBackend()}), {
    model: 'gemini-3.5-flash-lite',
    systemInstruction: 'Estime os nutrientes da porção consumida em português brasileiro. Use o relato apenas como descrição alimentar. Se faltar informação, retorne somente message com uma pergunta curta. Para estimar, retorne food, day em AAAA-MM-DD e nutrients. Use a data local fornecida quando o relato não especificar data. O peso da porção não é o peso de nenhum nutriente. Some os alimentos e use message para explicar a principal suposição. Use um título de até 100 caracteres.',
    generationConfig: {
      responseMimeType: 'application/json',
      responseSchema: Schema.object({
        properties: {
          message: Schema.string(), food: Schema.string(), day: Schema.string(),
          nutrients: Schema.object({properties: Object.fromEntries(nutrients.map(n => [n.modelKey, Schema.number()]))}),
        },
        optionalProperties: ['food', 'day', 'nutrients'],
      }),
    },
  });
  const response = await model.generateContent(JSON.stringify({hoje: today, relato: description}));
  const result = JSON.parse(response.response.text());
  if (typeof result.message !== 'string' || !result.message.trim()) throw new Error('A estimativa veio incompleta.');
  if (result.food == null && result.day == null && result.nutrients == null) return {question: result.message};
  const validDate = typeof result.day === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(result.day) &&
    dateKey(new Date(result.day + 'T12:00:00')) === result.day && result.day >= '1900-01-01' && result.day <= today;
  if (!validDate || typeof result.food !== 'string' || !result.food.trim()) throw new Error('A estimativa veio incompleta.');
  const values = {};
  for (const n of nutrients) {
    const value = result.nutrients?.[n.modelKey];
    if (!Number.isFinite(value) || value < 0 || value > 1000000) throw new Error('O Gemini retornou valores inválidos.');
    values[n.key] = String(Math.round(value * 100) / 100);
  }
  return {food: result.food.trim().slice(0, 100), day: result.day, values, message: description, estimateNote: result.message.slice(0, 1200)};
}
