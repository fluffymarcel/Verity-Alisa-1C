#region ExternalConnectionModule

// VERITY ALISA AI - narrow COM/ExternalConnection facade (Stage 045.2).
// All dialogue generation and persistence live in VerityConversationCore.
// This module validates primitive inputs, delegates, and returns delimited
// strings that external COM clients can consume reliably. No arbitrary code
// execution, no shell, no filesystem, no privileges.
// NOTE: 'For' loops fail to initialize in this module type; use 'While'.

// Ping proves the external connection module is reached and delegates to
// the production Core with a harmless read-only call (GetState).
Function VerityBridge_Ping() Export
	State = VerityConversationCore.GetState();
	Return "bridge=verity-external-bridge-v1|configuration=VerityAlisaAI|platform=8.3.27.1859|coreAvailable=true|coreMood=" + State.Mood + "|coreExpression=" + State.Expression;
EndFunction

Function VerityBridge_SendMessage(Text) Export
	If TypeOf(Text) <> Type("String") Then
		Text = "";
	EndIf;
	R = VerityConversationCore.SendMessage(Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_GetHistory() Export
	H = VerityConversationCore.GetHistory();
	N = H.Count();
	idx = 0;
	S = "";
	While idx < N Do
		E = H[idx];
		Txt = StrReplace(E.text, "~", "%7E");
		Txt = StrReplace(Txt, ";", "%3B");
		S = S + "role=" + E.role + ";text=" + Txt + ";time=" + E.time + "~";
		idx = idx + 1;
	EndDo;
	Return S;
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
