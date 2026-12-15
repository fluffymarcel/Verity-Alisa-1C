#region VerityConversationCore

// Stage 046 - production conversation engine, session isolation and persistence.
// The form contains no dialogue-generation logic; it calls these export methods.
// User isolation is provided by SystemSettingsStorage (per authenticated 1C user).
// Conversation IDs are generated internally; caller-supplied IDs are validated
// against the user's own conversation registry before any storage access.

#region Storage

Function StorageObject()
	Return "VerityConversationScope";
EndFunction

Function LoadValue(Key, DefaultValue)
	V = SystemSettingsStorage.Load(StorageObject(), Key);
	If V = Undefined Then
		Return DefaultValue;
	EndIf;
	Return V;
EndFunction

Procedure SaveValue(Key, Value)
	SystemSettingsStorage.Save(StorageObject(), Key, Value);
EndProcedure

Function ConversationObject(Id)
	Return StorageObject() + ":" + Id;
EndFunction

Function ValidConversation(Id)
	If TypeOf(Id) <> Type("String") Then
		Return False;
	EndIf;
	If Left(Id, 3) <> "vc-" Then
		Return False;
	EndIf;
	Ids = LoadValue("Conversations", New Array);
	idx = 0;
	found = False;
	While idx < Ids.Count() Do
		If Ids[idx] = Id Then
			found = True;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return found;
EndFunction

Function NewConversation() Export
	counter = Number(LoadValue("Counter", 0)) + 1;
	SaveValue("Counter", counter);
	Id = "vc-" + String(counter);
	Ids = LoadValue("Conversations", New Array);
	Ids.Add(Id);
	SaveValue("Conversations", Ids);
	SaveValue("Active", Id);
	SystemSettingsStorage.Save(ConversationObject(Id), "History", New Array);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", "Idle");
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", "Idle");
	Return Id;
EndFunction

Function ActiveConversation() Export
	Id = LoadValue("Active", "");
	If Not ValidConversation(Id) Then
		Id = NewConversation();
	EndIf;
	Return Id;
EndFunction

Function RestoreConversation(Id) Export
	If Not ValidConversation(Id) Then
		Return False;
	EndIf;
	SaveValue("Active", Id);
	Return True;
EndFunction

Function ListConversations() Export
	Return LoadValue("Conversations", New Array);
EndFunction

Function ReadHistory(Id)
	H = SystemSettingsStorage.Load(ConversationObject(Id), "History");
	If TypeOf(H) <> Type("Array") Then
		H = New Array;
	EndIf;
	Return H;
EndFunction

Procedure WriteHistory(Id, History)
	While History.Count() > 24 Do
		History.Delete(0);
	EndDo;
	SystemSettingsStorage.Save(ConversationObject(Id), "History", History);
EndProcedure

// Stage 046 migration: legacy CommonSettingsStorage data has no owner.
// Keep it intact; never assign one user's history to another identity.
Function MigrationStatus() Export
	Status = LoadValue("MigrationStatus", "");
	If Status = "" Then
		Legacy = CommonSettingsStorage.Load("VerityConversation", "History");
		If TypeOf(Legacy) = Type("Array") And Legacy.Count() > 0 Then
			Status = "legacy-preserved-unassigned";
		Else
			Status = "no-legacy-data";
		EndIf;
		SaveValue("MigrationStatus", Status);
	EndIf;
	Return Status;
EndFunction

#endregion

Function NewResult(Reply, Mood, Expression)
	R = New Structure;
	R.Insert("Reply", Reply);
	R.Insert("Mood", Mood);
	R.Insert("Expression", Expression);
	Return R;
EndFunction

Function NewResultEx(Id, Reply, Mood, Expression, ErrorText)
	R = New Structure;
	R.Insert("ConversationId", Id);
	R.Insert("Reply", Reply);
	R.Insert("Mood", Mood);
	R.Insert("Expression", Expression);
	R.Insert("Error", ErrorText);
	Return R;
EndFunction

Function EncodeEntry(Role, Text)
	S = New Structure;
	S.Insert("role", Role);
	S.Insert("text", Text);
	S.Insert("time", Format(CurrentUniversalDate(), "DF=yyyy-MM-dd HH:mm:ss"));
	Return S;
EndFunction

Function Generate(Text)
	Clean = TrimAll(Text);
	If IsBlankString(Clean) Then
		Return NewResult("", "Idle", "Idle");
	EndIf;
	If StrLen(Clean) > 4000 Then
		Clean = Left(Clean, 4000);
	EndIf;
	Generated = VerityVerityEngine.GenerateReply(Clean, Undefined);
	Reply = Generated.Reply;
	If IsBlankString(Reply) Then
		Reply = "Я запуталась в собственных нейронах. Спроси ещё раз, бро.";
	EndIf;
	R = NewResult(Reply, Generated.Mood, Generated.Expression);
	R.Insert("Clean", Clean);
	Return R;
EndFunction

// Session-aware exports used by the COM bridge.

Function SendMessageTo(Id, UserText) Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	If TypeOf(UserText) <> Type("String") Then
		UserText = "";
	EndIf;
	G = Generate(UserText);
	If G.Reply = "" Then
		Return NewResultEx(Id, "", G.Mood, G.Expression, "");
	EndIf;
	History = ReadHistory(Id);
	History.Add(EncodeEntry("user", G.Clean));
	History.Add(EncodeEntry("verity", G.Reply));
	WriteHistory(Id, History);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", G.Mood);
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", G.Expression);
	Return NewResultEx(Id, G.Reply, G.Mood, G.Expression, "");
EndFunction

Function GetHistoryFor(Id) Export
	If Not ValidConversation(Id) Then
		Return New Array;
	EndIf;
	Return ReadHistory(Id);
EndFunction

Function GetStateFor(Id) Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	Mood = SystemSettingsStorage.Load(ConversationObject(Id), "Mood");
	Expression = SystemSettingsStorage.Load(ConversationObject(Id), "Expression");
	If IsBlankString(Mood) Then Mood = "Idle"; EndIf;
	If IsBlankString(Expression) Then Expression = "Idle"; EndIf;
	Return NewResultEx(Id, "", Mood, Expression, "");
EndFunction

Function SaySomethingTo(Id) Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	Generated = VerityVerityEngine.GetRandomPhrase(Undefined);
	Reply = Generated.Reply;
	History = ReadHistory(Id);
	History.Add(EncodeEntry("verity", Reply));
	WriteHistory(Id, History);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", Generated.Mood);
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", Generated.Expression);
	Return NewResultEx(Id, Reply, Generated.Mood, Generated.Expression, "");
EndFunction

Function ResetConversation(Id) Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	SystemSettingsStorage.Save(ConversationObject(Id), "History", New Array);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", "Idle");
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", "Idle");
	Return NewResultEx(Id, "", "Idle", "Idle", "");
EndFunction

// Backward-compatible exports used by the native MainForm (active conversation).

Function SendMessage(UserText) Export
	Return SendMessageTo(ActiveConversation(), UserText);
EndFunction

Function GetHistory() Export
	Return GetHistoryFor(ActiveConversation());
EndFunction

Function GetState() Export
	Return GetStateFor(ActiveConversation());
EndFunction

Function SaySomething() Export
	Return SaySomethingTo(ActiveConversation());
EndFunction

Function ResetSession() Export
	Return ResetConversation(ActiveConversation());
EndFunction

#endregion
