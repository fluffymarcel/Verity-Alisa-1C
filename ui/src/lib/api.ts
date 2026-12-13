import { invoke } from '@tauri-apps/api/core';

export interface ChatReply {
  text: string;
  mood: string;
  expression: string;
}

export interface SessionState {
  turns: number;
  mood: string;
  expression: string;
}

export const sendMessage = (text: string) => invoke<ChatReply>('send_message', { text });
export const saySomething = () => invoke<ChatReply>('say_something');
export const resetSession = () => invoke<SessionState>('reset_session');
export const getState = () => invoke<SessionState>('get_state');
