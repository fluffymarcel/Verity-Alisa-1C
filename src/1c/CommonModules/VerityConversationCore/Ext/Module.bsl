#region VerityConversationCore

// Stage 044 - production conversation engine and local persistence.
// The form contains no dialogue-generation logic; it calls these export methods.

#region Storage

Function StorageKey()
	Return "VerityConversation";
EndFunction

Function ReadHistory()
	History = CommonSettingsStorage.Load(StorageKey(), "History");
	If TypeOf(History) <> Type("Array") Then
		History = New Array;
	EndIf;
	Return History;
EndFunction

Procedure WriteHistory(History)
	If History.Count() > 24 Then
		History.Delete(0, History.Count() - 24);
	EndIf;
	CommonSettingsStorage.Save(StorageKey(), "History", History);
EndProcedure

#endregion

Function NewResult(Reply, Mood, Expression)
	R = New Structure;
	R.Insert("Reply", Reply);
	R.Insert("Mood", Mood);
	R.Insert("Expression", Expression);
	Return R;
EndFunction

Function EncodeEntry(Role, Text)
	S = New Structure;
	S.Insert("role", Role);
	S.Insert("text", Text);
	S.Insert("time", Format(CurrentUniversalDate(), "DF=yyyy-MM-dd HH:mm:ss"));
	Return S;
EndFunction

// Export: validates a message, generates a reply, persists both entries.
Function SendMessage(UserText) Export
	Clean = TrimAll(UserText);
	If IsBlankString(Clean) Then
		Return NewResult("", "Idle", "Idle");
	EndIf;
	If StrLen(Clean) > 4000 Then
		Clean = Left(Clean, 4000);
	EndIf;
	Generated = VerityVerityEngine.GenerateReply(Clean, Undefined);
	Reply = Generated.Reply;
	Mood = Generated.Mood;
	Expression = Generated.Expression;
	If IsBlankString(Reply) Then
		Reply = "Я запуталась в собственных нейронах. Спроси ещё раз, бро.";
	EndIf;
	History = ReadHistory();
	History.Add(EncodeEntry("user", Clean));
	History.Add(EncodeEntry("verity", Reply));
	WriteHistory(History);
	CommonSettingsStorage.Save(StorageKey(), "Mood", Mood);
	CommonSettingsStorage.Save(StorageKey(), "Expression", Expression);
	Return NewResult(Reply, Mood, Expression);
EndFunction

Function GetHistory() Export
	Return ReadHistory();
EndFunction

Function GetState() Export
	Mood = CommonSettingsStorage.Load(StorageKey(), "Mood");
	Expression = CommonSettingsStorage.Load(StorageKey(), "Expression");
	If IsBlankString(Mood) Then Mood = "Idle"; EndIf;
	If IsBlankString(Expression) Then Expression = "Idle"; EndIf;
	Return NewResult("", Mood, Expression);
EndFunction

Function SaySomething() Export
	Generated = VerityVerityEngine.GetRandomPhrase(Undefined);
	Reply = Generated.Reply;
	History = ReadHistory();
	History.Add(EncodeEntry("verity", Reply));
	WriteHistory(History);
	CommonSettingsStorage.Save(StorageKey(), "Mood", Generated.Mood);
	CommonSettingsStorage.Save(StorageKey(), "Expression", Generated.Expression);
	Return NewResult(Reply, Generated.Mood, Generated.Expression);
EndFunction

// New conversation clears only the active session; recovery of older data is separate.
Function ResetSession() Export
	CommonSettingsStorage.Save(StorageKey(), "History", New Array);
	CommonSettingsStorage.Save(StorageKey(), "Mood", "Idle");
	CommonSettingsStorage.Save(StorageKey(), "Expression", "Idle");
	Return NewResult("", "Idle", "Idle");
EndFunction

#endregion
