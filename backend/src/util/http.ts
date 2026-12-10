import type { Response } from "express";

export interface ApiOk<T> {
  success: true;
  data: T;
}

export interface ApiErr {
  success: false;
  error: string;
}

export type ApiEnvelope<T> = ApiOk<T> | ApiErr;

export function sendOk<T>(res: Response, data: T, status = 200): void {
  res.status(status).json({ success: true, data } satisfies ApiOk<T>);
}

export function sendErr(res: Response, message: string, status = 500): void {
  res.status(status).json({ success: false, error: message } satisfies ApiErr);
}
