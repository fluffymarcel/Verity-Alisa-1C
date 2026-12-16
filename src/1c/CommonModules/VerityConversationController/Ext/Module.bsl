#region VerityConversationController

// Stage 048 - shared conversation orchestration for native form and COM bridge.
// Stage 049 - persistent character preferences, conversation history metadata
// and language-mode pass-through. Reuses VerityConversationCore and
// VerityVerityEngine without duplication; the Core stays storage/data only.

Function NewResult(Reply, Mood, Expression)
	R = New Structure;
	R.Insert("Reply", Reply);
	R.Insert("Mood", Mood);
	R.Insert("Expression", Expression);
	Return R;
EndFunction

#region ConversationDelegation

Function SendMessage(UserText) Export
	Return SendMessageTo(VerityConversationCore.ActiveConversation(), UserText);
EndFunction

Function SendMessageTo(ConversationId, UserText) Export
	Return VerityConversationCore.SendMessageToLanguage(ConversationId, UserText, LanguageMode());
EndFunction

Function GetHistory() Export
	Return VerityConversationCore.GetHistory();
EndFunction

Function GetHistoryFor(ConversationId) Export
	Return VerityConversationCore.GetHistoryFor(ConversationId);
EndFunction

Function GetState() Export
	Return VerityConversationCore.GetState();
EndFunction

Function GetStateFor(ConversationId) Export
	Return VerityConversationCore.GetStateFor(ConversationId);
EndFunction

Function SaySomething() Export
	Return VerityConversationCore.SaySomething(LanguageMode());
EndFunction

Function SaySomethingTo(ConversationId) Export
	Return VerityConversationCore.SaySomethingTo(ConversationId, LanguageMode());
EndFunction

Function ResetSession() Export
	Return VerityConversationCore.ResetSession();
EndFunction

Function ResetConversation(ConversationId) Export
	Return VerityConversationCore.ResetConversation(ConversationId);
EndFunction

Function NewConversation() Export
	Return VerityConversationCore.NewConversation();
EndFunction

Function RestoreConversation(ConversationId) Export
	Return VerityConversationCore.RestoreConversation(ConversationId);
EndFunction

Function ActiveConversation() Export
	Return VerityConversationCore.ActiveConversation();
EndFunction

Function ListConversations() Export
	Return VerityConversationCore.ListConversations();
EndFunction

// Newest-first summaries with derived titles, timestamps, message counts and
// the active marker. Shared by the native form and the COM bridge.
Function ListConversationSummaries() Export
	Return VerityConversationCore.ListConversationsDetailed();
EndFunction

Function DeleteConversation(ConversationId) Export
	Return VerityConversationCore.DeleteConversation(ConversationId);
EndFunction

#endregion

#region Preferences

// Supported values. Ukrainian/Surzhyk synthesis is not implemented by the
// production engine, so those modes are rejected rather than faked.
Function AllowedThemes() Export
	A = New Array;
	A.Add("Brainrot");
	A.Add("Balanced");
	A.Add("Calm");
	Return A;
EndFunction

Function AllowedLanguages() Export
	A = New Array;
	A.Add("Auto");
	A.Add("Russian");
	Return A;
EndFunction

Function NormalizeTheme(Value) Export
	If TypeOf(Value) <> Type("String") Then
		Return "Brainrot";
	EndIf;
	V = TrimAll(Value);
	If V = "Balanced" Or V = "Calm" Or V = "Brainrot" Then
		Return V;
	EndIf;
	Return "Brainrot";
EndFunction

Function NormalizeLanguage(Value) Export
	If TypeOf(Value) <> Type("String") Then
		Return "Auto";
	EndIf;
	V = TrimAll(Value);
	If V = "Auto" Or V = "Russian" Then
		Return V;
	EndIf;
	Return "Auto";
EndFunction

Function NormalizeBoolean(Value, DefaultValue) Export
	If TypeOf(Value) = Type("Boolean") Then
		Return Value;
	EndIf;
	If TypeOf(Value) = Type("String") Then
		V = Lower(TrimAll(Value));
		If V = "true" Or V = "yes" Or V = "1" Then
			Return True;
		EndIf;
		If V = "false" Or V = "no" Or V = "0" Then
			Return False;
		EndIf;
	EndIf;
	If TypeOf(Value) = Type("Number") Then
		Return Value <> 0;
	EndIf;
	Return DefaultValue;
EndFunction

// Preferences are stored per authenticated 1C user by SystemSettingsStorage.
// Optional arguments keep the Stage 048 four-argument contract working.
Procedure SavePreferences(ThemeMode = "", ReducedMotion = Undefined, CharacterVisibility = Undefined, LanguageMode = "", ShowTimestamps = Undefined, ShowStatus = Undefined) Export
	If ShowTimestamps = Undefined Then
		ShowTimestamps = LoadPreferences().ShowTimestamps;
	EndIf;
	If ShowStatus = Undefined Then
		ShowStatus = LoadPreferences().ShowStatus;
	EndIf;
	SystemSettingsStorage.Save("VerityPreferences", "ThemeMode", NormalizeTheme(ThemeMode));
	SystemSettingsStorage.Save("VerityPreferences", "ReducedMotion", NormalizeBoolean(ReducedMotion, False));
	SystemSettingsStorage.Save("VerityPreferences", "CharacterVisibility", NormalizeBoolean(CharacterVisibility, True));
	SystemSettingsStorage.Save("VerityPreferences", "LanguageMode", NormalizeLanguage(LanguageMode));
	SystemSettingsStorage.Save("VerityPreferences", "ShowTimestamps", NormalizeBoolean(ShowTimestamps, True));
	SystemSettingsStorage.Save("VerityPreferences", "ShowStatus", NormalizeBoolean(ShowStatus, True));
EndProcedure

Function LoadPreferences() Export
	R = New Structure;
	Theme = SystemSettingsStorage.Load("VerityPreferences", "ThemeMode");
	Motion = SystemSettingsStorage.Load("VerityPreferences", "ReducedMotion");
	Vis = SystemSettingsStorage.Load("VerityPreferences", "CharacterVisibility");
	Lang = SystemSettingsStorage.Load("VerityPreferences", "LanguageMode");
	Ts = SystemSettingsStorage.Load("VerityPreferences", "ShowTimestamps");
	St = SystemSettingsStorage.Load("VerityPreferences", "ShowStatus");
	R.Insert("ThemeMode", NormalizeTheme(Theme));
	R.Insert("ReducedMotion", NormalizeBoolean(Motion, False));
	R.Insert("CharacterVisibility", NormalizeBoolean(Vis, True));
	R.Insert("LanguageMode", NormalizeLanguage(Lang));
	R.Insert("ShowTimestamps", NormalizeBoolean(Ts, True));
	R.Insert("ShowStatus", NormalizeBoolean(St, True));
	Return R;
EndFunction

// The generation language actually used by the production engine.
Function LanguageMode() Export
	Return LoadPreferences().LanguageMode;
EndFunction

#endregion

#endregion
