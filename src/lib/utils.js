import { clsx } from 'clsx'
import { twMerge } from 'tailwind-merge'

export function cn(...inputs) {
  return twMerge(clsx(inputs))
}

/** Số lượng NUMBER: nhóm hàng nghìn, tối đa 3 số lẻ. */
export function fmtQty(n) {
  if (n === null || n === undefined || n === '') return '—'
  return new Intl.NumberFormat('en-US', { maximumFractionDigits: 3 }).format(Number(n))
}

export const round3 = (n) => Math.round(n * 1000) / 1000

export function pad(n, w = 2) { return String(n).padStart(w, '0') }

/** Date -> 'YYYY-MM-DD HH:mm' */
export function fmtDate(d) {
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`
}
export function parseDate(s) { return s ? new Date(s.replace(' ', 'T')) : null }
