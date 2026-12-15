#region FormEvents

&AtServer
Procedure OnCreateAtServer(Cancel, StandardProcessing)
	Prefs = VerityConversationController.LoadPreferences();
	UIThemeMode = Prefs.ThemeMode;
	ReducedMotion = Prefs.ReducedMotion;
	
	If Constants.UIThemeMode.Get() = "" Then
		Constants.UIThemeMode.Set(UIThemeMode);
	EndIf;
	If Constants.ReducedMotion.Get() = False Then
		Constants.ReducedMotion.Set(ReducedMotion);
	EndIf;
	
	ChatHistory = "";
	ChatBubbleUser = "USER: (waiting for your wisdom...)";
	History = VerityConversationController.GetHistory();
	For Each Entry In History Do
		If Entry.role = "user" Then
			ChatHistory = ChatHistory + Chars.LF + "USER: " + Entry.text;
		Else
			ChatHistory = ChatHistory + Chars.LF + "VERITY: " + Entry.text;
		EndIf;
	EndDo;
	If IsBlankString(ChatHistory) Then
		ChatBubbleVerity = "VERITY: Прівєт, habibi! Я тут, я всё контролирую. Навєрно.";
		ChatHistory = "--- Conversation Started ---" + Chars.LF + ChatBubbleVerity;
	Else
		ChatBubbleVerity = "VERITY: " + History[History.Count() - 1].text;
	EndIf;
	
EndProcedure

#endregion

#region CommandHandlers

&AtClient
Procedure UIThemeModeOnChange(Item)
	SaveVisualPreferencesAtServer(UIThemeMode, ReducedMotion);
EndProcedure

&AtClient
Procedure ReducedMotionOnChange(Item)
	SaveVisualPreferencesAtServer(UIThemeMode, ReducedMotion);
EndProcedure

&AtServer
Procedure SaveVisualPreferencesAtServer(Theme, Motion)
	VerityConversationController.SavePreferences(Theme, Motion, True, "Auto");
	Constants.UIThemeMode.Set(Theme);
	Constants.ReducedMotion.Set(Motion);
EndProcedure

&AtClient
Procedure SendMessageExecute(Command)
	
	If IsBlankString(ThisObject.UserMessage) Then
		Return;
	EndIf;
	
	UserText = ThisObject.UserMessage;
	ThisObject.UserMessage = "";
	
	ThisObject.ChatBubbleUser = "👤 USER: " + UserText;
	AppendToHistory(ThisObject.ChatBubbleUser);
	
	Res = GenerateVerityReplyServer(UserText);
	
	ThisObject.ChatBubbleVerity = "💬 VERITY [Expression: " + Res.Expression + " | Mood: " + Res.Mood + "]: " + Res.Reply;
	AppendToHistory(ThisObject.ChatBubbleVerity);
	
	SetMascotExpressionClient(Res.Expression);
	
EndProcedure

&AtClient
Procedure SaySomethingExecute(Command)
	
	Res = GetRandomVerityPhraseServer();
	ThisObject.ChatBubbleVerity = "💬 VERITY [Expression: " + Res.Expression + " | Mood: " + Res.Mood + "]: " + Res.Reply;
	AppendToHistory(ThisObject.ChatBubbleVerity);
	
	SetMascotExpressionClient(Res.Expression);
	
EndProcedure

&AtClient
Procedure NewConversationExecute(Command)
	NewConversationAtServer();
	ThisObject.ChatHistory = "--- New Conversation Started ---";
	ThisObject.ChatBubbleVerity = "VERITY: Нова сесія готова. Чим займемось?";
	ThisObject.ChatBubbleUser = "USER: (new conversation)";
	SetMascotExpressionClient("Happy");
EndProcedure

&AtServer
Procedure NewConversationAtServer()
	VerityConversationController.NewConversation();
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
Procedure SaveVisualPreferences()
	VerityConversationController.SavePreferences(UIThemeMode, ReducedMotion, True, "Auto");
	Constants.UIThemeMode.Set(UIThemeMode);
	Constants.ReducedMotion.Set(ReducedMotion);
EndProcedure

#endregion

#region Client

&AtClient
Procedure AppendToHistory(Text)
	If IsBlankString(ThisObject.ChatHistory) Then
		ThisObject.ChatHistory = Text;
	Else
		ThisObject.ChatHistory = ThisObject.ChatHistory + Chars.LF + Text;
	EndIf;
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
