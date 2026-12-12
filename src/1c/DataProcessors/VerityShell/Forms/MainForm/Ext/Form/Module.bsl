#region FormEvents

&AtServer
Procedure OnCreateAtServer(Cancel, StandardProcessing)
	
	If Constants.UIThemeMode.Get() = "" Then
		UIThemeMode = "Brainrot";
	Else
		UIThemeMode = Constants.UIThemeMode.Get();
	EndIf;
	
	ReducedMotion = Constants.ReducedMotion.Get();
	
	ChatBubbleVerity = "💬 VERITY [Expression: Happy | Mood: Happy]: Прівєт, habibi! Я тут, я всё контролирую. Навєрно. שלום!";
	ChatBubbleUser = "👤 USER: (waiting for your wisdom...)";
	ChatHistory = "--- Conversation Started ---" + Chars.LF + ChatBubbleVerity;
	
EndProcedure

#endregion

#region CommandHandlers

&AtClient
Procedure UIThemeModeOnChange(Item)
	SaveVisualPreferences();
EndProcedure

&AtClient
Procedure ReducedMotionOnChange(Item)
	SaveVisualPreferences();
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

#endregion

#region Server

&AtServer
Procedure SaveVisualPreferences()
	Constants.UIThemeMode.Set(UIThemeMode);
	Constants.ReducedMotion.Set(ReducedMotion);
EndProcedure

&AtServer
Function GenerateVerityReplyServer(UserText)
	Return VerityVerityEngine.GenerateReply(UserText, Undefined);
EndFunction

&AtServer
Function GetRandomVerityPhraseServer()
	Return VerityVerityEngine.GetRandomPhrase(Undefined);
EndFunction

#endregion

#region Client

// Client-side mapping: engine expression -> CommonPicture shown in the mascot control.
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

&AtClient
Procedure AppendToHistory(NewText)
	If IsBlankString(ThisObject.ChatHistory) Then
		ThisObject.ChatHistory = NewText;
	Else
		ThisObject.ChatHistory = ThisObject.ChatHistory + Chars.LF + NewText;
	EndIf;
EndProcedure
