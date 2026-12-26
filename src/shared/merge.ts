/** A list the user is editing (`mine`) while the stored one goes from `old` to `now`: what came or went there does so here, and own changes stay. */
export const mergeList = (old: string[], now: string[], mine: string[]): string[] =>
  [...mine.filter((x) => !old.includes(x) || now.includes(x)), ...now.filter((x) => !old.includes(x) && !mine.includes(x))];
