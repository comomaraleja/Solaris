/** Minúsculas y sin tildes: "peña" y "pena" se encuentran entre sí. */
export function normalize(text: string): string {
  return text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase();
}

export function matches(query: string, ...fields: string[]): boolean {
  const q = normalize(query.trim());
  if (!q) return true;
  return q.split(/\s+/).every((word) => fields.some((f) => normalize(f).includes(word)));
}
