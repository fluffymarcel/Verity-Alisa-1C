#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::sync::Mutex;
use tauri::State;
use verity_core::Session;

#[derive(serde::Serialize)]
#[serde(rename_all = "camelCase")]
struct ChatReply {
    text: String,
    mood: String,
    expression: String,
}

#[derive(serde::Serialize)]
#[serde(rename_all = "camelCase")]
struct SessionState {
    turns: usize,
    mood: String,
    expression: String,
}

struct AppState {
    session: Mutex<Session>,
}

impl AppState {
    fn new() -> Self {
        Self {
            session: Mutex::new(Session::new(24)),
        }
    }
}

fn view(session: &Session) -> SessionState {
    SessionState {
        turns: session.turns.len(),
        mood: "Smug".into(),
        expression: "Idle".into(),
    }
}

#[tauri::command]
fn send_message(text: String, state: State<'_, AppState>) -> Result<ChatReply, String> {
    let trimmed = text.trim();
    if trimmed.is_empty() || trimmed.len() > 4000 {
        return Err("empty or oversized message".into());
    }
    let mut session = state
        .session
        .lock()
        .map_err(|_| "session unavailable".to_string())?;
    let reply = verity_core::respond(trimmed, &mut session);
    Ok(ChatReply {
        text: reply.text,
        mood: reply.mood.into(),
        expression: reply.expression.into(),
    })
}

#[tauri::command]
fn say_something(state: State<'_, AppState>) -> Result<ChatReply, String> {
    let mut session = state
        .session
        .lock()
        .map_err(|_| "session unavailable".to_string())?;
    let reply = verity_core::respond("Скажи ещё что-нибудь", &mut session);
    Ok(ChatReply {
        text: reply.text,
        mood: reply.mood.into(),
        expression: reply.expression.into(),
    })
}

#[tauri::command]
fn get_state(state: State<'_, AppState>) -> Result<SessionState, String> {
    let session = state
        .session
        .lock()
        .map_err(|_| "session unavailable".to_string())?;
    Ok(view(&session))
}

#[tauri::command]
fn reset_session(state: State<'_, AppState>) -> Result<SessionState, String> {
    let mut session = state
        .session
        .lock()
        .map_err(|_| "session unavailable".to_string())?;
    *session = Session::new(24);
    Ok(view(&session))
}

pub fn run() {
    tauri::Builder::default()
        .manage(AppState::new())
        .invoke_handler(tauri::generate_handler![
            send_message,
            say_something,
            get_state,
            reset_session
        ])
        .run(tauri::generate_context!())
        .expect("VERITY ALISA AI failed to start");
}
