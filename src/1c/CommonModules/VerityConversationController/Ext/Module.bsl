#region VerityConversationController

// Stage 048 - shared conversation orchestration for native form and COM bridge.
// Reuses VerityConversationCore and VerityVerityEngine without duplication.

Function NewResult(Reply, Mood, Expression)
	R = New Structure;
	R.Insert("Reply", Reply);
	R.Insert("Mood", Mood);
	R.Insert("Expression", Expression);
	Return R;
EndFunction

Function SendMessage(UserText) Export
	Return VerityConversationCore.SendMessage(UserText);
EndFunction

Function SendMessageTo(ConversationId, UserText) Export
	Return VerityConversationCore.SendMessageTo(ConversationId, UserText);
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
	Return VerityConversationCore.SaySomething();
EndFunction

Function SaySomethingTo(ConversationId) Export
	Return VerityConversationCore.SaySomethingTo(ConversationId);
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

Function ListConversations() Export
	Return VerityConversationCore.ListConversations();
EndFunction

// Character preferences persistence (Theme, ReducedMotion, CharacterVisibility, LanguageMode)
Procedure SavePreferences(ThemeMode, ReducedMotion, CharacterVisibility, LanguageMode) Export
	SystemSettingsStorage.Save("VerityPreferences", "ThemeMode", ThemeMode);
	SystemSettingsStorage.Save("VerityPreferences", "ReducedMotion", ReducedMotion);
	SystemSettingsStorage.Save("VerityPreferences", "CharacterVisibility", CharacterVisibility);
	SystemSettingsStorage.Save("VerityPreferences", "LanguageMode", LanguageMode);
EndProcedure

Function LoadPreferences() Export
	R = New Structure;
	Theme = SystemSettingsStorage.Load("VerityPreferences", "ThemeMode");
	Motion = SystemSettingsStorage.Load("VerityPreferences", "ReducedMotion");
	Vis = SystemSettingsStorage.Load("VerityPreferences", "CharacterVisibility");
	Lang = SystemSettingsStorage.Load("VerityPreferences", "LanguageMode");
	
	If IsBlankString(Theme) Then Theme = "Brainrot"; EndIf;
	If TypeOf(Motion) <> Type("Boolean") Then Motion = False; EndIf;
	If TypeOf(Vis) <> Type("Boolean") Then Vis = True; EndIf;
	If IsBlankString(Lang) Then Lang = "Auto"; EndIf;
	
	R.Insert("ThemeMode", Theme);
	R.Insert("ReducedMotion", Motion);
	R.Insert("CharacterVisibility", Vis);
	R.Insert("LanguageMode", Lang);
	Return R;
EndFunction

#endregion
