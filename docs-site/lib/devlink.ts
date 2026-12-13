// Cliente de DevLink (protocolo en docs/DEVLINK.md). No depende de React: lo usa el provider de la UI
// y también se puede correr desde Node para probarlo contra el juego.

import type { GameState, Hello } from "./types";

export type Status = "connecting" | "open" | "closed";

interface Message {
  event: string;
  req: number | null;
  data: Record<string, unknown>;
}

type Listener = (data: any) => void; // eslint-disable-line @typescript-eslint/no-explicit-any

export class DevLinkError extends Error {}

export class DevLinkClient {
  status: Status = "closed";
  hello: Hello | null = null;

  private ws: WebSocket | null = null;
  private nextReq = 1;
  private pending = new Map<number, { resolve: (m: Message) => void; reject: (e: Error) => void; timer: ReturnType<typeof setTimeout> }>();
  private listeners = new Map<string, Set<Listener>>();
  private retry: ReturnType<typeof setTimeout> | null = null;
  private wanted = false;
  private attempts = 0;

  constructor(private url = "ws://127.0.0.1:8765") {}

  /** Eventos: "status", "hello", "state", "zone_entered", "zone_exited" y cualquier otro del juego. */
  on(event: string, fn: Listener): () => void {
    if (!this.listeners.has(event)) this.listeners.set(event, new Set());
    this.listeners.get(event)!.add(fn);
    return () => this.listeners.get(event)?.delete(fn);
  }

  /** Conecta y reconecta solo (con espera creciente) hasta que se llame a `close()`. */
  connect(): void {
    this.wanted = true;
    this.open();
  }

  close(): void {
    this.wanted = false;
    if (this.retry) clearTimeout(this.retry);
    this.ws?.close();
  }

  /** Manda un comando y espera su respuesta. Rechaza con DevLinkError si el juego responde `error`. */
  request(cmd: string, payload: Record<string, unknown> = {}, timeoutMs = 4000): Promise<Message> {
    if (this.status !== "open" || !this.ws) return Promise.reject(new DevLinkError("El juego no está conectado."));
    const req = this.nextReq++;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(req);
        reject(new DevLinkError("El juego no respondió."));
      }, timeoutMs);
      this.pending.set(req, { resolve, reject, timer });
      this.ws!.send(JSON.stringify({ cmd, req, ...payload }));
    });
  }

  ping() {
    return this.request("ping");
  }

  async inspect(): Promise<GameState> {
    return (await this.request("inspect")).data as unknown as GameState;
  }

  async goto(id: string): Promise<{ id: string; position: number[] }> {
    return (await this.request("goto", { id })).data as { id: string; position: number[] };
  }

  private setStatus(status: Status) {
    this.status = status;
    this.emit("status", status);
  }

  private emit(event: string, data?: unknown) {
    this.listeners.get(event)?.forEach((fn) => fn(data));
  }

  private open() {
    if (this.ws && this.ws.readyState <= WebSocket.OPEN) return;
    this.setStatus("connecting");
    const ws = new WebSocket(this.url);
    this.ws = ws;
    ws.onmessage = (e) => this.onMessage(JSON.parse(String(e.data)) as Message);
    ws.onclose = () => {
      if (this.ws !== ws) return;
      this.ws = null;
      this.hello = null;
      this.pending.forEach((p) => { clearTimeout(p.timer); p.reject(new DevLinkError("Se cerró la conexión.")); });
      this.pending.clear();
      this.setStatus("closed");
      if (this.wanted) {
        this.retry = setTimeout(() => this.open(), Math.min(1000 * 2 ** this.attempts++, 5000));
      }
    };
    // onerror siempre va seguido de onclose, que es donde se reintenta.
    ws.onerror = () => {};
  }

  private onMessage(msg: Message) {
    if (msg.event === "hello") {
      this.attempts = 0;
      this.hello = msg.data as unknown as Hello;
      this.setStatus("open");
      this.emit("hello", this.hello);
      return;
    }
    if (msg.req != null && this.pending.has(msg.req)) {
      const p = this.pending.get(msg.req)!;
      this.pending.delete(msg.req);
      clearTimeout(p.timer);
      if (msg.event === "error") p.reject(new DevLinkError(String(msg.data.msg ?? "error")));
      else p.resolve(msg);
      return;
    }
    this.emit(msg.event, msg.data);
  }
}
