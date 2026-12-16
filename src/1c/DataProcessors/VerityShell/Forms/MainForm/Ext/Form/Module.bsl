#region FormEvents

&AtServer
Procedure OnCreateAtServer(Cancel, StandardProcessing)
	Prefs = VerityConversationController.LoadPreferences();
	ThisObject.UIThemeMode = Prefs.ThemeMode;
	ThisObject.ReducedMotion = Prefs.ReducedMotion;
	ThisObject.CharacterVisibility = Prefs.CharacterVisibility;
	ThisObject.LanguageMode = Prefs.LanguageMode;
	ThisObject.ShowTimestamps = Prefs.ShowTimestamps;
	ThisObject.ShowStatus = Prefs.ShowStatus;
	ThisObject.SendBusy = False;
	ThisObject.LastError = "";
	ThisObject.ConversationNumber = 0;
	ThisObject.DiagnosticsInfo = "";
	ApplyPreferenceVisuals(Prefs);
	ApplyView(GetConversationViewServer());
EndProcedure

&AtClient
Procedure OnOpen(Cancel)
	SetMascotExpressionClient(ThisObject.MascotExpression);
EndProcedure

#endregion

#region CommandHandlers

&AtClient
Procedure SendMessageExecute(Command)
	If ThisObject.SendBusy Then
		Return;
	EndIf;
	If IsBlankString(TrimAll(ThisObject.UserMessage)) Then
		ThisObject.LastError = "Пустое сообщение не отправлено";
		Return;
	EndIf;
	UserText = ThisObject.UserMessage;
	ThisObject.SendBusy = True;
	Items.SendButton.Enabled = False;
	Items.SaySomethingButton.Enabled = False;
	Res = GenerateVerityReplyServer(UserText);
	If Res.Error <> "" Then
		ThisObject.LastError = "Ошибка разговора: " + Res.Error;
		ThisObject.ChatBubbleVerity = "VERITY: (ошибка разговора: " + Res.Error + ")";
	ElsIf IsBlankString(Res.Reply) Then
		ThisObject.LastError = "Генерация не вернула ответ; сообщение не сохранено";
		ThisObject.ChatBubbleVerity = "VERITY: (генерация не удалась, сообщение не сохранено)";
	Else
		ThisObject.LastError = "";
		ThisObject.UserMessage = "";
		ThisObject.ChatBubbleUser = "USER: " + UserText;
		AppendToHistory(ThisObject.ChatBubbleUser);
		ThisObject.ChatBubbleVerity = "VERITY: " + Res.Reply;
		AppendToHistory(ThisObject.ChatBubbleVerity);
		ThisObject.CharacterStatus = "Настроение: " + Res.Mood + "  ·  Выражение: " + Res.Expression;
		ThisObject.MascotExpression = Res.Expression;
		SetMascotExpressionClient(Res.Expression);
		RefreshHistoryListClient();
	EndIf;
	ThisObject.SendBusy = False;
	Items.SendButton.Enabled = True;
	Items.SaySomethingButton.Enabled = True;
EndProcedure

&AtClient
Procedure SaySomethingExecute(Command)
	If ThisObject.SendBusy Then
		Return;
	EndIf;
	ThisObject.SendBusy = True;
	Items.SendButton.Enabled = False;
	Items.SaySomethingButton.Enabled = False;
	Res = GetRandomVerityPhraseServer();
	If Res.Error <> "" Or IsBlankString(Res.Reply) Then
		ThisObject.LastError = "Не удалось получить реплику VERITY";
	Else
		ThisObject.LastError = "";
		ThisObject.ChatBubbleVerity = "VERITY: " + Res.Reply;
		AppendToHistory(ThisObject.ChatBubbleVerity);
		ThisObject.CharacterStatus = "Настроение: " + Res.Mood + "  ·  Выражение: " + Res.Expression;
		ThisObject.MascotExpression = Res.Expression;
		SetMascotExpressionClient(Res.Expression);
		RefreshHistoryListClient();
	EndIf;
	ThisObject.SendBusy = False;
	Items.SendButton.Enabled = True;
	Items.SaySomethingButton.Enabled = True;
EndProcedure

&AtClient
Procedure NewConversationExecute(Command)
	NewConversationAtServer();
	ThisObject.ConversationNumber = 0;
	ThisObject.LastError = "";
	ApplyViewAtClient(GetConversationViewServer());
EndProcedure

&AtClient
Procedure OpenConversationExecute(Command)
	Res = OpenConversationByNumberServer(ThisObject.ConversationNumber);
	If Not Res.Ok Then
		ThisObject.LastError = Res.Error;
		Return;
	EndIf;
	ThisObject.LastError = "";
	ThisObject.ConversationNumber = 0;
	ApplyViewAtClient(GetConversationViewServer());
EndProcedure

&AtClient
Procedure DeleteConversationExecute(Command)
	Id = GetConversationIdByNumberServer(ThisObject.ConversationNumber);
	If IsBlankString(Id) Then
		ThisObject.LastError = "Разговор не найден";
		Return;
	EndIf;
	Answer = DoQueryBox("Удалить выбранный разговор? История будет потеряна.",
		QuestionDialogMode.YesNo, DialogReturnCode.No);
	If Answer <> DialogReturnCode.Yes Then
		Return;
	EndIf;
	Res = DeleteConversationServer(Id);
	If Not Res.Deleted Then
		ThisObject.LastError = "Не удалось удалить: " + Res.Error;
		Return;
	EndIf;
	ThisObject.LastError = "";
	ThisObject.ConversationNumber = 0;
	ApplyViewAtClient(GetConversationViewServer());
EndProcedure

&AtClient
Procedure RefreshConversationsExecute(Command)
	ThisObject.LastError = "";
	ApplyViewAtClient(GetConversationViewServer());
EndProcedure

&AtClient
Procedure PreferencesOnChange(Item)
	Check = ValidatePreferenceInput(ThisObject.UIThemeMode, ThisObject.LanguageMode);
	If Not Check.ThemeValid Or Not Check.LanguageValid Then
		ThisObject.LastError = "Тема: Brainrot, Balanced или Calm. Язык: Auto или Russian. Введённое значение не сохранено.";
		Return;
	EndIf;
	SavePreferencesAtServer(ThisObject.UIThemeMode, ThisObject.ReducedMotion, ThisObject.CharacterVisibility,
		ThisObject.LanguageMode, ThisObject.ShowTimestamps, ThisObject.ShowStatus);
	ThisObject.LastError = "";
	ApplyViewAtClient(GetConversationViewServer());
EndProcedure

&AtClient
Procedure DiagnosticsExecute(Command)
	ThisObject.DiagnosticsInfo = GetDiagnosticsServer();
	Items.DiagnosticsInfo.Visible = Not Items.DiagnosticsInfo.Visible;
EndProcedure

#endregion

#region Server

&AtServer
Function GenerateVerityReplyServer(UserText)
	Return VerityConversationController.SendMessage(UserText);
EndFunction

&AtServer
Function GetRandomVerityPhraseServer()
	Return VerityConversationController.SaySomething();
EndFunction

&AtServer
Procedure NewConversationAtServer()
	VerityConversationController.NewConversation();
EndProcedure

&AtServer
Procedure ApplyPreferenceVisuals(Prefs)
	Items.MascotBox.Visible = Prefs.CharacterVisibility;
	Items.StatusBox.Visible = Prefs.ShowStatus;
	Constants.UIThemeMode.Set(Prefs.ThemeMode);
	Constants.ReducedMotion.Set(Prefs.ReducedMotion);
EndProcedure

&AtServer
Function ValidatePreferenceInput(Theme, Language)
	R = New Structure;
	R.Insert("Theme", VerityConversationController.NormalizeTheme(Theme));
	R.Insert("Language", VerityConversationController.NormalizeLanguage(Language));
	// Deliberately no And: the platform evaluates all operands, so TrimAll on a
	// non-string value must stay inside its own guard.
	R.Insert("ThemeValid", False);
	If TypeOf(Theme) = Type("String") Then
		R.ThemeValid = (R.Theme = TrimAll(Theme));
	EndIf;
	R.Insert("LanguageValid", False);
	If TypeOf(Language) = Type("String") Then
		R.LanguageValid = (R.Language = TrimAll(Language));
	EndIf;
	Return R;
EndFunction

&AtServer
Procedure SavePreferencesAtServer(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus)
	VerityConversationController.SavePreferences(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus);
	Prefs = VerityConversationController.LoadPreferences();
	ThisObject.UIThemeMode = Prefs.ThemeMode;
	ThisObject.ReducedMotion = Prefs.ReducedMotion;
	ThisObject.CharacterVisibility = Prefs.CharacterVisibility;
	ThisObject.LanguageMode = Prefs.LanguageMode;
	ThisObject.ShowTimestamps = Prefs.ShowTimestamps;
	ThisObject.ShowStatus = Prefs.ShowStatus;
	ApplyPreferenceVisuals(Prefs);
EndProcedure

&AtServer
Function GreetingText()
	Return "VERITY: Прівєт, habibi! Я тут, я всё контролирую. Навєрно.";
EndFunction

// Single view builder shared by open/send/new/refresh paths. Rendering only;
// no dialogue generation and no storage duplication.
&AtServer
Function GetConversationViewServer()
	Prefs = VerityConversationController.LoadPreferences();
	History = VerityConversationController.GetHistory();
	State = VerityConversationController.GetState();
	Text = "";
	idx = 0;
	While idx < History.Count() Do
		Entry = History[idx];
		If Entry.role = "user" Then
			Line = "USER: " + Entry.text;
		Else
			Line = "VERITY: " + Entry.text;
		EndIf;
		If Prefs.ShowTimestamps And Not IsBlankString(Entry.time) Then
			If StrLen(Entry.time) >= 8 Then
				Line = "[" + Right(Entry.time, 8) + "] " + Line;
			EndIf;
		EndIf;
		If idx > 0 Then
			Text = Text + Chars.LF;
		EndIf;
		Text = Text + Line;
		idx = idx + 1;
	EndDo;
	BubbleVerity = GreetingText();
	LastVerity = "";
	idx = History.Count() - 1;
	While idx >= 0 And IsBlankString(LastVerity) Do
		If History[idx].role = "verity" Then
			LastVerity = History[idx].text;
		EndIf;
		idx = idx - 1;
	EndDo;
	If Not IsBlankString(LastVerity) Then
		BubbleVerity = "VERITY: " + LastVerity;
	EndIf;
	BubbleUser = "";
	idx = History.Count() - 1;
	While idx >= 0 And IsBlankString(BubbleUser) Do
		If History[idx].role = "user" Then
			BubbleUser = History[idx].text;
		EndIf;
		idx = idx - 1;
	EndDo;
	If Not IsBlankString(BubbleUser) Then
		BubbleUser = "USER: " + BubbleUser;
	EndIf;
	StatusText = "Настроение: " + State.Mood + "  ·  Выражение: " + State.Expression;
	V = New Structure;
	V.Insert("HistoryText", Text);
	V.Insert("BubbleVerity", BubbleVerity);
	V.Insert("BubbleUser", BubbleUser);
	V.Insert("StatusText", StatusText);
	V.Insert("ListText", BuildConversationListText());
	V.Insert("Expression", State.Expression);
	V.Insert("Mood", State.Mood);
	V.Insert("ConversationId", State.ConversationId);
	Return V;
EndFunction

&AtServer
Function BuildConversationListText()
	Summaries = VerityConversationController.ListConversationSummaries();
	Text = "";
	i = 1;
	While i <= Summaries.Count() Do
		S = Summaries[i - 1];
		Mark = "  ";
		If S.IsActive Then
			Mark = "* ";
		EndIf;
		When = S.Updated;
		If IsBlankString(When) Then
			When = S.Created;
		EndIf;
		If StrLen(When) >= 16 Then
			When = Left(When, 16);
		EndIf;
		Line = "[" + String(i) + "] " + Mark + S.Title + "  (" + String(S.MessageCount) + " сообщ. · " + When + ")";
		If i > 1 Then
			Text = Text + Chars.LF;
		EndIf;
		Text = Text + Line;
		i = i + 1;
	EndDo;
	If IsBlankString(Text) Then
		Text = "(Разговоров пока нет)";
	EndIf;
	Return Text;
EndFunction

&AtServer
Procedure ApplyView(View)
	ThisObject.ChatHistory = View.HistoryText;
	ThisObject.ChatBubbleVerity = View.BubbleVerity;
	ThisObject.ChatBubbleUser = View.BubbleUser;
	ThisObject.CharacterStatus = View.StatusText;
	ThisObject.ConversationList = View.ListText;
	ThisObject.MascotExpression = View.Expression;
EndProcedure

&AtServer
Function OpenConversationByNumberServer(Number)
	R = New Structure;
	R.Insert("Ok", False);
	R.Insert("Error", "Укажите номер разговора из списка");
	If TypeOf(Number) <> Type("Number") Then
		Return R;
	EndIf;
	Summaries = VerityConversationController.ListConversationSummaries();
	If Number < 1 Or Number > Summaries.Count() Then
		R.Error = "Номер вне диапазона списка";
		Return R;
	EndIf;
	Id = Summaries[Number - 1].ConversationId;
	If Not VerityConversationController.RestoreConversation(Id) Then
		R.Error = "Разговор недоступен";
		Return R;
	EndIf;
	R.Ok = True;
	R.Error = "";
	Return R;
EndFunction

&AtServer
Function GetConversationIdByNumberServer(Number)
	If TypeOf(Number) <> Type("Number") Then
		Return "";
	EndIf;
	Summaries = VerityConversationController.ListConversationSummaries();
	If Number < 1 Or Number > Summaries.Count() Then
		Return "";
	EndIf;
	Return Summaries[Number - 1].ConversationId;
EndFunction

&AtServer
Function DeleteConversationServer(Id)
	Return VerityConversationController.DeleteConversation(Id);
EndFunction

&AtServer
Function GetDiagnosticsServer()
	State = VerityConversationController.GetState();
	Summaries = VerityConversationController.ListConversationSummaries();
	Text = "Ядро: VerityConversationCore (production BSL)" + Chars.LF
		+ "Активный разговор: " + State.ConversationId + Chars.LF
		+ "Разговоров в архиве: " + String(Summaries.Count()) + Chars.LF
		+ "Язык ответов: " + VerityConversationController.LanguageMode() + Chars.LF
		+ "Платформа: 8.3.27.1859 · Оффлайн · Без сети";
	Return Text;
EndFunction

#endregion

#region Client

&AtClient
Procedure ApplyViewAtClient(View)
	ThisObject.ChatHistory = View.HistoryText;
	ThisObject.ChatBubbleVerity = View.BubbleVerity;
	ThisObject.ChatBubbleUser = View.BubbleUser;
	ThisObject.CharacterStatus = View.StatusText;
	ThisObject.ConversationList = View.ListText;
	ThisObject.MascotExpression = View.Expression;
	If ThisObject.CharacterVisibility Then
		SetMascotExpressionClient(View.Expression);
	EndIf;
	Items.MascotBox.Visible = ThisObject.CharacterVisibility;
	Items.StatusBox.Visible = ThisObject.ShowStatus;
EndProcedure

&AtClient
Procedure AppendToHistory(Text)
	Line = Text;
	If ThisObject.ShowTimestamps Then
		Line = "[" + Format(CurrentDate(), "DF=HH:mm:ss") + "] " + Text;
	EndIf;
	If IsBlankString(ThisObject.ChatHistory) Then
		ThisObject.ChatHistory = Line;
	Else
		ThisObject.ChatHistory = ThisObject.ChatHistory + Chars.LF + Line;
	EndIf;
EndProcedure

&AtClient
Procedure RefreshHistoryListClient()
	View = GetConversationViewServer();
	ThisObject.ConversationList = View.ListText;
EndProcedure

&AtClient
Procedure SetMascotExpressionClient(ExprName)
	If ExprName = "Happy" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionHappy;
	ElsIf ExprName = "Smug" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionSmug;
	ElsIf ExprName = "Confused" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionConfused;
	ElsIf ExprName = "Suspicious" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionSuspicious;
	ElsIf ExprName = "Offended" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionOffended;
	ElsIf ExprName = "EvilGrin" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionEvilGrin;
	ElsIf ExprName = "Wholesome" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionWholesome;
	ElsIf ExprName = "Sleepy" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionSleepy;
	ElsIf ExprName = "Chaos" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionChaos;
	ElsIf ExprName = "Genius" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionGenius;
	ElsIf ExprName = "Shocked" Then
		Items.MascotPicture.Picture = PictureLib.VerityExpressionShocked;
	Else
		Items.MascotPicture.Picture = PictureLib.VerityExpressionIdle;
	EndIf;
EndProcedure

#endregion

