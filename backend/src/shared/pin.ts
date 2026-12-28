const COMMON_WEAK_PINS = new Set([
  '123456',
  '654321',
  '111111',
  '000000',
  '121212',
  '112233',
  '102030',
  '123123',
  '696969',
  '222222',
  '999999',
  '131313',
]);

export function isWeakPin(pin: string): boolean {
  if (!/^\d{6}$/.test(pin)) return true;

  // All digits identical (e.g. 000000)
  if (new Set(pin.split('')).size === 1) return true;

  // Ascending or descending sequences (e.g. 234567, 876543)
  let ascending = true;
  let descending = true;
  for (let i = 1; i < pin.length; i++) {
    const prev = pin.charCodeAt(i - 1);
    const curr = pin.charCodeAt(i);
    if (curr !== prev + 1) ascending = false;
    if (curr !== prev - 1) descending = false;
  }
  if (ascending || descending) return true;

  // Three repeated pairs (e.g. 343434)
  if (pin.slice(0, 2) === pin.slice(2, 4) && pin.slice(2, 4) === pin.slice(4, 6)) {
    return true;
  }

  return COMMON_WEAK_PINS.has(pin);
}
