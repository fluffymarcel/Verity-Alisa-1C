#region ExternalConnectionModule

// VERITY ALISA AI - narrow COM/ExternalConnection facade (Stage 046).
// Stage 049: preferences and conversation history metadata added. All dialogue
// generation, session isolation, preference validation and persistence live in
// VerityConversationController / VerityConversationCore. This module validates
// primitive inputs, delegates, and returns delimited strings the COM client
// can consume. No arbitrary code execution, no shell, no filesystem.
// NOTE: 'For' loops fail to initialize in this module type; use 'While'.
// NOTE: caller-supplied conversation IDs are validated inside the Core.

Function VerityBridge_Ping() Export
	State = VerityConversationController.GetState();
	Return "bridge=verity-external-bridge-v1|configuration=VerityAlisaAI|platform=8.3.27.1859|coreAvailable=true|coreMood=" + State.Mood + "|coreExpression=" + State.Expression;
EndFunction

Function VerityBridge_MigrationStatus() Export
	Return "Status=" + VerityConversationCore.MigrationStatus();
EndFunction

Function VerityBridge_NewConversation() Export
	Id = VerityConversationController.NewConversation();
	Return "ConversationId=" + Id + "|Error=";
EndFunction

Function VerityBridge_ListConversations() Export
	Ids = VerityConversationController.ListConversations();
	S = "";
	idx = 0;
	While idx < Ids.Count() Do
		S = S + Ids[idx] + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

// Newest-first conversation summaries: id;title;created;updated;count;active~
// Field separators inside a title are masked so the record stays parseable.
Function VerityBridge_ListConversationsDetailed() Export
	Summaries = VerityConversationController.ListConversationSummaries();
	S = "";
	idx = 0;
	While idx < Summaries.Count() Do
		E = Summaries[idx];
		Title = StrReplace(E.Title, ";", "%3B");
		Title = StrReplace(Title, "~", "%7E");
		Title = StrReplace(Title, "|", "%7C");
		Active = "false";
		If E.IsActive Then
			Active = "true";
		EndIf;
		S = S + "id=" + E.ConversationId + ";title=" + Title + ";created=" + E.Created
			+ ";updated=" + E.Updated + ";count=" + String(E.MessageCount) + ";active=" + Active + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

Function VerityBridge_DeleteConversation(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	R = VerityConversationController.DeleteConversation(Id);
	Deleted = "false";
	If R.Deleted Then
		Deleted = "true";
	EndIf;
	Return "Deleted=" + Deleted + "|ConversationId=" + R.ConversationId + "|NewActiveId=" + R.NewActiveId + "|Error=" + R.Error;
EndFunction

Function VerityBridge_LoadPreferences() Export
	P = VerityConversationController.LoadPreferences();
	Vis = "false";
	If P.CharacterVisibility Then
		Vis = "true";
	EndIf;
	Motion = "false";
	If P.ReducedMotion Then
		Motion = "true";
	EndIf;
	Ts = "false";
	If P.ShowTimestamps Then
		Ts = "true";
	EndIf;
	St = "false";
	If P.ShowStatus Then
		St = "true";
	EndIf;
	Return "ThemeMode=" + P.ThemeMode + "|ReducedMotion=" + Motion + "|CharacterVisibility=" + Vis
		+ "|LanguageMode=" + P.LanguageMode + "|ShowTimestamps=" + Ts + "|ShowStatus=" + St;
EndFunction

Function VerityBridge_SavePreferences(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus) Export
	VerityConversationController.SavePreferences(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus);
	Return VerityBridge_LoadPreferences();
EndFunction

Function VerityBridge_RestoreConversation(Id) Export
	Ok = VerityConversationController.RestoreConversation(Id);
	If Ok Then
		Return "Restored=true|ConversationId=" + Id + "|Error=";
	Else
		Return "Restored=false|ConversationId=" + Id + "|Error=InvalidConversationId";
	EndIf;
EndFunction

Function VerityBridge_SendMessageTo(Id, Text) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationController.SendMessageTo(Id, Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_GetHistoryFor(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	H = VerityConversationController.GetHistoryFor(Id);
	idx = 0;
	S = "";
	While idx < H.Count() Do
		E = H[idx];
		Txt = StrReplace(E.text, "~", "%7E");
		Txt = StrReplace(Txt, ";", "%3B");
		S = S + "role=" + E.role + ";text=" + Txt + ";time=" + E.time + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

Function VerityBridge_GetStateFor(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.GetStateFor(Id);
	Return "ConversationId=" + R.ConversationId + "|Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SaySomethingTo(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.SaySomethingTo(Id);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_ResetConversation(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.ResetConversation(Id);
	Return "ConversationId=" + R.ConversationId + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SendMessage(Text) Export
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationController.SendMessage(Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_GetHistory() Export
	Return VerityBridge_GetHistoryFor(VerityConversationController.ActiveConversation());
EndFunction

Function VerityBridge_GetState() Export
	R = VerityConversationController.GetState();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_SaySomething() Export
	R = VerityConversationController.SaySomething();
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_ResetSession() Export
	R = VerityConversationController.ResetSession();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

#endregion
