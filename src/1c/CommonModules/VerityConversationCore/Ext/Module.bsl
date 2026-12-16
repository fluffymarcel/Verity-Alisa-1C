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

// Stage 049 - conversation presentation metadata.
// Titles are derived from the first user message; no external summarizer.

Function NowStamp()
	Return Format(CurrentUniversalDate(), "DF=yyyy-MM-dd HH:mm:ss");
EndFunction

Function FallbackTitle()
	Return "Нова розмова";
EndFunction

Function TitleFromText(Text)
	If TypeOf(Text) <> Type("String") Then
		Return "";
	EndIf;
	Clean = TrimAll(Text);
	Clean = StrReplace(Clean, Chars.LF, " ");
	Clean = StrReplace(Clean, Chars.CR, " ");
	Clean = StrReplace(Clean, Chars.Tab, " ");
	While Find(Clean, "  ") > 0 Do
		Clean = StrReplace(Clean, "  ", " ");
	EndDo;
	Clean = TrimAll(Clean);
	If IsBlankString(Clean) Then
		Return "";
	EndIf;
	If StrLen(Clean) > 60 Then
		Return Left(Clean, 60) + "...";
	EndIf;
	Return Clean;
EndFunction

Function FirstUserText(History)
	idx = 0;
	While idx < History.Count() Do
		Entry = History[idx];
		If Entry.role = "user" Then
			Return Entry.text;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return "";
EndFunction

Function LastByRole(History, Role)
	idx = History.Count() - 1;
	While idx >= 0 Do
		Entry = History[idx];
		If Entry.role = Role Then
			Return Entry.text;
		EndIf;
		idx = idx - 1;
	EndDo;
	Return "";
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
	SystemSettingsStorage.Save(ConversationObject(Id), "Title", FallbackTitle());
	SystemSettingsStorage.Save(ConversationObject(Id), "Created", NowStamp());
	SystemSettingsStorage.Save(ConversationObject(Id), "Updated", NowStamp());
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

// Stage 049 - history navigation data: newest first, with derived title,
// timestamps, message count and active marker. Previews only; full history
// stays in per-conversation storage.
Function ListConversationsDetailed() Export
	Ids = ListConversations();
	Active = LoadValue("Active", "");
	Result = New Array;
	idx = Ids.Count() - 1;
	While idx >= 0 Do
		Id = Ids[idx];
		ObjectName = ConversationObject(Id);
		History = ReadHistory(Id);
		Title = SystemSettingsStorage.Load(ObjectName, "Title");
		If IsBlankString(Title) Then
			Title = TitleFromText(FirstUserText(History));
		EndIf;
		If IsBlankString(Title) Then
			Title = FallbackTitle();
		EndIf;
		Created = SystemSettingsStorage.Load(ObjectName, "Created");
		If TypeOf(Created) <> Type("String") Then
			Created = "";
		EndIf;
		Updated = SystemSettingsStorage.Load(ObjectName, "Updated");
		If TypeOf(Updated) <> Type("String") Then
			Updated = "";
		EndIf;
		Entry = New Structure;
		Entry.Insert("ConversationId", Id);
		Entry.Insert("Title", Title);
		Entry.Insert("Created", Created);
		Entry.Insert("Updated", Updated);
		Entry.Insert("MessageCount", History.Count());
		If Id = Active Then
			Entry.Insert("IsActive", True);
		Else
			Entry.Insert("IsActive", False);
		EndIf;
		Result.Add(Entry);
		idx = idx - 1;
	EndDo;
	Return Result;
EndFunction

Function HasConversation(Id)
	Ids = ListConversations();
	idx = 0;
	While idx < Ids.Count() Do
		If Ids[idx] = Id Then
			Return True;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return False;
EndFunction

Function NewDeleteResult(Deleted, Id, NewActiveId, ErrorText)
	R = New Structure;
	R.Insert("Deleted", Deleted);
	R.Insert("ConversationId", Id);
	R.Insert("NewActiveId", NewActiveId);
	R.Insert("Error", ErrorText);
	Return R;
EndFunction

// Deletion never accepts arbitrary storage keys: the ID must be registered
// for the authenticated user. Removed conversations are unregistered and their
// payload cleared so the data is unreachable through the production API.
Function DeleteConversation(Id) Export
	If Not ValidConversation(Id) Then
		Return NewDeleteResult(False, Id, "", "InvalidConversationId");
	EndIf;
	Ids = ListConversations();
	Remaining = New Array;
	idx = 0;
	While idx < Ids.Count() Do
		If Ids[idx] <> Id Then
			Remaining.Add(Ids[idx]);
		EndIf;
		idx = idx + 1;
	EndDo;
	SaveValue("Conversations", Remaining);
	SystemSettingsStorage.Save(ConversationObject(Id), "History", New Array);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", "");
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", "");
	SystemSettingsStorage.Save(ConversationObject(Id), "Title", "");
	SystemSettingsStorage.Save(ConversationObject(Id), "Created", "");
	SystemSettingsStorage.Save(ConversationObject(Id), "Updated", "");
	NewActive = LoadValue("Active", "");
	If Id = NewActive Then
		If Remaining.Count() > 0 Then
			NewActive = Remaining[Remaining.Count() - 1];
			SaveValue("Active", NewActive);
		Else
			NewActive = NewConversation();
		EndIf;
	EndIf;
	Return NewDeleteResult(True, Id, NewActive, "");
EndFunction

Function TouchConversation(Id)
	SystemSettingsStorage.Save(ConversationObject(Id), "Updated", NowStamp());
EndFunction

Function EnsureTitle(Id, UserText)
	ObjectName = ConversationObject(Id);
	Title = SystemSettingsStorage.Load(ObjectName, "Title");
	If IsBlankString(Title) Or Title = FallbackTitle() Then
		NewTitle = TitleFromText(UserText);
		If Not IsBlankString(NewTitle) Then
			SystemSettingsStorage.Save(ObjectName, "Title", NewTitle);
		EndIf;
	EndIf;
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

Function Generate(Text, LanguageMode)
	Clean = TrimAll(Text);
	If IsBlankString(Clean) Then
		Return NewResult("", "Idle", "Idle");
	EndIf;
	If StrLen(Clean) > 4000 Then
		Clean = Left(Clean, 4000);
	EndIf;
	Generated = VerityVerityEngine.GenerateReply(Clean, Undefined, LanguageMode);
	Reply = Generated.Reply;
	If IsBlankString(Reply) Then
		Reply = "Я запуталась в собственных нейронах. Спроси ещё раз, бро.";
	EndIf;
	R = NewResult(Reply, Generated.Mood, Generated.Expression);
	R.Insert("Clean", Clean);
	Return R;
EndFunction

// Session-aware exports used by the COM bridge.

Function SendMessageToLanguage(Id, UserText, LanguageMode) Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	If TypeOf(UserText) <> Type("String") Then
		UserText = "";
	EndIf;
	G = Generate(UserText, LanguageMode);
	If G.Reply = "" Then
		Return NewResultEx(Id, "", G.Mood, G.Expression, "");
	EndIf;
	History = ReadHistory(Id);
	History.Add(EncodeEntry("user", G.Clean));
	History.Add(EncodeEntry("verity", G.Reply));
	WriteHistory(Id, History);
	EnsureTitle(Id, G.Clean);
	TouchConversation(Id);
	SystemSettingsStorage.Save(ConversationObject(Id), "Mood", G.Mood);
	SystemSettingsStorage.Save(ConversationObject(Id), "Expression", G.Expression);
	Return NewResultEx(Id, G.Reply, G.Mood, G.Expression, "");
EndFunction

Function SendMessageTo(Id, UserText) Export
	Return SendMessageToLanguage(Id, UserText, Undefined);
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

Function SaySomethingTo(Id, LanguageMode = "Auto") Export
	If Not ValidConversation(Id) Then
		Return NewResultEx("", "", "Idle", "Idle", "InvalidConversationId");
	EndIf;
	Generated = VerityVerityEngine.GetRandomPhrase(Undefined, LanguageMode);
	Reply = Generated.Reply;
	History = ReadHistory(Id);
	History.Add(EncodeEntry("verity", Reply));
	WriteHistory(Id, History);
	TouchConversation(Id);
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
	SystemSettingsStorage.Save(ConversationObject(Id), "Title", FallbackTitle());
	SystemSettingsStorage.Save(ConversationObject(Id), "Updated", NowStamp());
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

Function SaySomething(LanguageMode = "Auto") Export
	Return SaySomethingTo(ActiveConversation(), LanguageMode);
EndFunction

Function ResetSession() Export
	Return ResetConversation(ActiveConversation());
EndFunction

#endregion
