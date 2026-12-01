export const nutrients = [
  {key:'kcal', label:'Calorias', unit:'kcal', modelKey:'caloriesKcal', color:'orange'},
  {key:'grams', label:'Proteínas', unit:'g', modelKey:'proteinGrams', color:'green'},
  {key:'carbs', label:'Carboidratos', unit:'g', modelKey:'carbohydrateGrams', color:'gold'},
  {key:'fat', label:'Gorduras', unit:'g', modelKey:'fatGrams', color:'lavender'},
];

export const format = new Intl.NumberFormat('pt-BR', {maximumFractionDigits: 2});
export const dateKey = date => [date.getFullYear(), date.getMonth() + 1, date.getDate()].map(n => String(n).padStart(2,'0')).join('-');
export const showDate = value => value.split('-').reverse().join('/');
export const todayKey = () => dateKey(new Date());
export function interval(period, start, end) {
  if (period === 'custom') return {start, end, id: `range_${start}_${end}`};
  const date = new Date(start + 'T12:00:00');
  const first = new Date(date);
  const last = new Date(date);
  if (period === 'week') {
    first.setDate(date.getDate() - ((date.getDay() + 6) % 7));
    last.setTime(first.getTime());
    last.setDate(first.getDate() + 6);
  }
  if (period === 'month') {
    first.setDate(1);
    last.setMonth(date.getMonth() + 1, 0);
  }
  return {start:dateKey(first),end:dateKey(last),id:period};
}
export function readAmounts(values, minimum = 0) {
  const amounts = {};
  for (const {key,label} of nutrients) {
    const raw = String(values[key] ?? '').trim();
    if (!raw) continue;
    const amount = Number(raw.replace(',', '.'));
    if (!/^\d+(?:[.,]\d{1,2})?$/.test(raw) || amount < minimum || amount > 1000000) {
      throw new Error(`Confira o valor de ${label.toLowerCase()}.`);
    }
    amounts[key] = amount;
  }
  return amounts;
}
