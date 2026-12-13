<script lang="ts">
  import { onMount, tick } from 'svelte';
  import { sendMessage, saySomething, resetSession, getState, type ChatReply, type SessionState } from './lib/api';

  interface Message { id: number; author: 'verity' | 'user'; text: string; }

  let messages: Message[] = [{ id: 0, author: 'verity', text: 'Прівєт, habibi! Я тут, я всё контролирую. Навєрно.' }];
  let draft = '';
  let busy = false;
  let error = '';
  let state: SessionState = { turns: 0, mood: 'Smug', expression: 'Idle' };
  let historyEl: HTMLDivElement;

  const expressions: Record<string, string> = {
    Idle: 'Idle.png', Happy: 'Happy.png', Smug: 'Smug.png', Confused: 'Confused.png',
    Suspicious: 'Suspicious.png', Offended: 'Offended.png', EvilGrin: 'EvilGrin.png',
    Wholesome: 'Wholesome.png', Sleepy: 'Sleepy.png', Chaos: 'Chaos.png',
    Genius: 'Genius.png', Shocked: 'Shocked.png'
  };

  function apply(reply: ChatReply) {
    messages = [...messages, { id: Date.now() + Math.random(), author: 'verity', text: reply.text }];
    state = { turns: state.turns + 1, mood: reply.mood, expression: reply.expression };
  }

  async function scrollDown() {
    await tick();
    if (historyEl) historyEl.scrollTop = historyEl.scrollHeight;
  }

  async function submit() {
    const text = draft.trim();
    if (!text || busy) return;
    draft = '';
    busy = true;
    error = '';
    messages = [...messages, { id: Date.now() + Math.random(), author: 'user', text }];
    await scrollDown();
    try {
      apply(await sendMessage(text));
    } catch (e) {
      error = String(e);
    } finally {
      busy = false;
      await scrollDown();
    }
  }

  function keydown(e: KeyboardEvent) {
    if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); submit(); }
  }

  async function random() {
    if (busy) return;
    busy = true;
    try { apply(await saySomething()); } catch (e) { error = String(e); }
    finally { busy = false; await scrollDown(); }
  }

  async function reset() {
    if (busy) return;
    state = await resetSession();
    messages = [{ id: Date.now(), author: 'verity', text: 'НовийConversation. Я знову найрозумніша. Математично.' }];
    error = '';
    await scrollDown();
  }

  onMount(async () => {
    try { state = await getState(); } catch { /* offline state default */ }
    await scrollDown();
  });
</script>

<div class="app">
  <aside class="character">
    <img class="mascot" src={expressions[state.expression] ?? 'Idle.png'} alt="Verity" />
    <h1>VERITY ALISA AI</h1>
    <p class="status">LOCAL · OFFLINE</p>
    <p class="mood">Mood: <strong>{state.mood}</strong></p>
    <p class="expression">Expression: {state.expression}</p>
    <button class="ghost" on:click={reset}>New conversation</button>
  </aside>

  <main class="chat">
    <div class="history" bind:this={historyEl}>
      {#each messages as m (m.id)}
        <div class="bubble {m.author}">{m.text}</div>
      {/each}
      {#if busy}<div class="bubble verity pending">Verity is thinking (probably)...</div>{/if}
    </div>
    {#if error}<div class="error">{error}</div>{/if}
    <div class="composer">
      <textarea bind:value={draft} on:keydown={keydown} placeholder="Напиши щось, bro..." rows="2"></textarea>
      <div class="actions">
        <button on:click={submit} disabled={!draft.trim() || busy}>Send</button>
        <button on:click={random} disabled={busy}>Скажи ещё что-нибудь</button>
      </div>
    </div>
  </main>
</div>
