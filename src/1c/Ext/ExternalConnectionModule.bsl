#region ExternalConnectionModule

// VERITY ALISA AI - narrow COM/ExternalConnection facade (Stage 046).
// All dialogue generation, session isolation and persistence live only in
// VerityConversationCore. This module validates primitive inputs, delegates,
// and returns delimited strings that external COM clients can consume.
// No arbitrary code execution, no shell, no filesystem, no privileges.
// NOTE: 'For' loops fail to initialize in this module type; use 'While'.
// NOTE: caller-supplied conversation IDs are validated inside the Core.

Function VerityBridge_Ping() Export
	State = VerityConversationCore.GetState();
	Return "bridge=verity-external-bridge-v1|configuration=VerityAlisaAI|platform=8.3.27.1859|coreAvailable=true|coreMood=" + State.Mood + "|coreExpression=" + State.Expression;
EndFunction

Function VerityBridge_MigrationStatus() Export
	Return "Status=" + VerityConversationCore.MigrationStatus();
EndFunction

Function VerityBridge_NewConversation() Export
	Id = VerityConversationCore.NewConversation();
	Return "ConversationId=" + Id + "|Error=";
EndFunction

Function VerityBridge_ListConversations() Export
	Ids = VerityConversationCore.ListConversations();
	S = "";
	idx = 0;
	While idx < Ids.Count() Do
		S = S + Ids[idx] + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

Function VerityBridge_RestoreConversation(Id) Export
	Ok = VerityConversationCore.RestoreConversation(Id);
	If Ok Then
		Return "Restored=true|ConversationId=" + Id;
	Else
		Return "Restored=false|ConversationId=" + Id;
	EndIf;
EndFunction

Function VerityBridge_SendMessageTo(Id, Text) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationCore.SendMessageTo(Id, Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_GetHistoryFor(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	H = VerityConversationCore.GetHistoryFor(Id);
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
	R = VerityConversationCore.GetStateFor(Id);
	Return "ConversationId=" + R.ConversationId + "|Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SaySomethingTo(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationCore.SaySomethingTo(Id);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_ResetConversation(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationCore.ResetConversation(Id);
	Return "ConversationId=" + R.ConversationId + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SendMessage(Text) Export
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationCore.SendMessage(Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_GetHistory() Export
	Return VerityBridge_GetHistoryFor(VerityConversationCore.ActiveConversation());
EndFunction

Function VerityBridge_GetState() Export
	R = VerityConversationCore.GetState();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_SaySomething() Export
	R = VerityConversationCore.SaySomething();
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_ResetSession() Export
	R = VerityConversationCore.ResetSession();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

#endregion
