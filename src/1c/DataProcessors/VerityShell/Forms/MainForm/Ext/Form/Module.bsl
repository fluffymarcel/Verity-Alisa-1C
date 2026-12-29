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
	ThisObject.ActiveWorkspace = "QuickSlop";
	InitStudioDefaultsAtServer();
	ApplyPreferenceVisuals(Prefs);
	ApplyView(GetConversationViewServer());
EndProcedure

&AtClient
Procedure OnOpen(Cancel)
	Items.MascotFallback.Visible = False;
	Items.MascotPicture.Visible = True;
	SetMascotExpressionClient(ThisObject.MascotExpression);
	ApplyWorkspaceClient(ThisObject.ActiveWorkspace);
EndProcedure

#endregion

#region CommandHandlers

&AtClient
Procedure NavQuickSlopExecute(Command)
	SwitchWorkspaceClient("QuickSlop");
EndProcedure

&AtClient
Procedure NavImageExecute(Command)
	SwitchWorkspaceClient("Image");
EndProcedure

&AtClient
Procedure NavMemeExecute(Command)
	SwitchWorkspaceClient("Meme");
EndProcedure

&AtClient
Procedure NavSocialExecute(Command)
	SwitchWorkspaceClient("Social");
EndProcedure

&AtClient
Procedure NavCharacterExecute(Command)
	SwitchWorkspaceClient("Character");
EndProcedure

&AtClient
Procedure NavStoryExecute(Command)
	SwitchWorkspaceClient("Story");
EndProcedure

&AtClient
Procedure NavChaosExecute(Command)
	SwitchWorkspaceClient("Chaos");
EndProcedure

&AtClient
Procedure NavLibraryExecute(Command)
	SwitchWorkspaceClient("Library");
EndProcedure

&AtClient
Procedure NavChatExecute(Command)
	SwitchWorkspaceClient("Chat");
EndProcedure

&AtClient
Procedure NavSettingsExecute(Command)
	SwitchWorkspaceClient("Settings");
EndProcedure

&AtClient
Procedure QuickSlopGenerateExecute(Command)
	Items.SlopGenerateButton.Enabled = False;
	ThisObject.ContentStatus = "Quick Slop: готовлю черновик...";
	Seed = 0;
	If TypeOf(ThisObject.SlopVariation) = Type("Number") Then
		Seed = Int(ThisObject.SlopVariation);
	EndIf;
	Res = QuickSlopStudioServer(ThisObject.SlopTopic, ThisObject.SlopFormat, ThisObject.SlopLanguage, ThisObject.SlopIncludeImage, Seed, ThisObject.SlopConfirmPaid);
	Items.SlopGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure ChaosGenerateExecute(Command)
	Items.ChaosGenerateButton.Enabled = False;
	ThisObject.ContentStatus = "Random Chaos: generating a playful surprise...";
	Seed = 0;
	If TypeOf(ThisObject.ChaosSeed) = Type("Number") Then
		Seed = Int(ThisObject.ChaosSeed);
	EndIf;
	Count = 1;
	If TypeOf(ThisObject.ChaosVariations) = Type("Number") Then Count = Int(ThisObject.ChaosVariations); EndIf;
	Res = RandomChaosStudioServer(Seed, ThisObject.ChaosIncludeImage, ThisObject.ChaosConfirmPaid, Count, ThisObject.ChaosReroll);
	Items.ChaosGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure CharacterVariationExecute(Command)
	Items.CharacterGenerateButton.Enabled = False;
	Res = CharacterVariationServer(ThisObject.CharacterProfileNumber, ThisObject.CharacterVariationKind,
		ThisObject.CharacterIncludeImage, ThisObject.CharacterConfirmPaid);
	Items.CharacterGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure GalleryPrevExecute(Command)
	N = 1;
	If TypeOf(ThisObject.LibraryNumber) = Type("Number") Then N = Int(ThisObject.LibraryNumber); EndIf;
	If N > 1 Then N = N - 1; EndIf;
	ThisObject.LibraryNumber = N;
	Res = LibraryPreviewServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure GalleryNextExecute(Command)
	N = 1;
	If TypeOf(ThisObject.LibraryNumber) = Type("Number") Then N = Int(ThisObject.LibraryNumber); EndIf;
	N = N + 1;
	ThisObject.LibraryNumber = N;
	Res = LibraryPreviewServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure VeritySuggestExecute(Command)
	Res = VerityStudioSuggestionServer(ThisObject.ActiveWorkspace);
	ThisObject.VerityIdeaText = Res.ContentId;
	If ThisObject.ActiveWorkspace = "Meme" Then
		ThisObject.MemeTopic = Res.ContentId;
	ElsIf ThisObject.ActiveWorkspace = "Social" Then
		ThisObject.SocialTopic = Res.ContentId;
	ElsIf ThisObject.ActiveWorkspace = "Character" Then
		ThisObject.CharacterName = Res.ContentId;
	ElsIf ThisObject.ActiveWorkspace = "Story" Then
		ThisObject.StoryPremise = Res.ContentId;
	ElsIf ThisObject.ActiveWorkspace = "Chaos" Then
		ThisObject.ChaosReroll = "event";
	Else
		ThisObject.SlopTopic = Res.ContentId;
	EndIf;
	ThisObject.ContentStatus = Res.StatusText;
	ThisObject.GallerySummary = Res.Output;
	SetMascotMoodClient(Res.Caption);
EndProcedure
&AtClient
Procedure ImageGenerateExecute(Command)
	If IsBlankString(TrimAll(ThisObject.ImagePrompt)) Then
		ThisObject.ImageProgress = "Введите промпт для изображения";
		ThisObject.ContentStatus = "EmptyPrompt: укажите промпт для изображения.";
		SetMascotMoodClient("Confused");
		Return;
	EndIf;
	Items.ImageGenerateButton.Enabled = False;
	ThisObject.ImageProgress = "Запрос отправлен провайдеру...";
	ThisObject.ContentStatus = "Image Generator: провайдер " + ThisObject.ImageProviderInput + " / " + ThisObject.ImageModelInput;
	Res = GenerateImageServer(ThisObject.ImagePrompt, ThisObject.ImageProviderInput, ThisObject.ImageModelInput, ThisObject.ImageSizeInput, ThisObject.ImageConfirmPaid);
	Items.ImageGenerateButton.Enabled = True;
	If Res.Success Then
		ThisObject.ImageProgress = Res.Classification + " · " + Res.Provider + " · " + Res.ContentId;
	Else
		ThisObject.ImageProgress = Res.ErrorCode + ": " + Res.Error;
	EndIf;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure ImageCancelExecute(Command)
	Msg = CancelImageServer();
	ThisObject.ImageProgress = "Запрошена отмена. Флаг будет учтён перед следующим запросом.";
	ThisObject.ContentStatus = Msg;
	SetMascotMoodClient("Thinking");
EndProcedure

&AtClient
Procedure MemeGenerateExecute(Command)
	Items.MemeGenerateButton.Enabled = False;
	Seed = 0;
	If TypeOf(ThisObject.MemeVariation) = Type("Number") Then Seed = Int(ThisObject.MemeVariation); EndIf;
	Res = MemeStudioServer(ThisObject.MemeTopic, ThisObject.MemeStyle, ThisObject.MemeTop, ThisObject.MemeBottom,
		ThisObject.MemeLanguage, Seed, ThisObject.MemeIncludeImage, ThisObject.MemeConfirmPaid);
	Items.MemeGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure SocialGenerateExecute(Command)
	Items.SocialGenerateButton.Enabled = False;
	Res = SocialStudioServer(ThisObject.SocialPlatform, ThisObject.SocialTopic, ThisObject.SocialTone,
		ThisObject.SocialCount, ThisObject.SocialIncludeImage, ThisObject.SocialConfirmPaid, ThisObject.SocialLanguage);
	Items.SocialGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure CharacterGenerateExecute(Command)
	Items.CharacterGenerateButton.Enabled = False;
	Res = CharacterProfileStudioServer(ThisObject.CharacterName, ThisObject.CharacterAppearance,
		ThisObject.CharacterPersonality, ThisObject.CharacterVisualStyle, ThisObject.CharacterSetting,
		ThisObject.CharacterVariationKind, ThisObject.CharacterIncludeImage, ThisObject.CharacterConfirmPaid,
		ThisObject.CharacterLanguage, 0);
	Items.CharacterGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure StoryGenerateExecute(Command)
	Items.StoryGenerateButton.Enabled = False;
	Res = StoryStudioServer(ThisObject.StoryPremise, ThisObject.StoryHero, ThisObject.StorySetting,
		ThisObject.StoryTone, ThisObject.StoryLength, ThisObject.StorySceneCount,
		ThisObject.StoryIllustrateScenes, ThisObject.StoryConfirmPaid, ThisObject.StoryLanguage);
	Items.StoryGenerateButton.Enabled = True;
	ApplyGenerationResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryRefreshExecute(Command)
	RefreshLibraryClient();
EndProcedure

&AtClient
Procedure LibraryPreviewExecute(Command)
	Res = LibraryPreviewServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryFavoriteExecute(Command)
	Res = LibraryActionServer("Favorite", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryRegenerateExecute(Command)
	Items.LibraryRegenerateButton.Enabled = False;
	ThisObject.ContentStatus = "Перегенерация выбранной записи...";
	Res = LibraryActionServer("Regenerate", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	Items.LibraryRegenerateButton.Enabled = True;
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryDeleteExecute(Command)
	Id = LibraryResolveIdServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	If IsBlankString(Id) Then
		ThisObject.ContentStatus = "InvalidSelection: выберите номер записи из списка библиотеки.";
		SetMascotMoodClient("Confused");
		Return;
	EndIf;
	Answer = DoQueryBox("Удалить запись " + Id + "? Метаданные и связанный файл изображения будут удалены.",
		QuestionDialogMode.YesNo, DialogReturnCode.No);
	If Answer <> DialogReturnCode.Yes Then
		Return;
	EndIf;
	Res = LibraryActionServer("Delete", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryCopyExecute(Command)
	Res = LibraryCopyServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	If Not Res.Success Then
		ThisObject.ContentStatus = Res.StatusText;
		SetMascotMoodClient("Confused");
		Return;
	EndIf;
	ThisObject.ContentOutput = Res.Output;
	ThisObject.ContentStatus = Res.StatusText;
	SetMascotMoodClient("Happy");
EndProcedure

&AtClient
Procedure LibraryExportTxtExecute(Command)
	Res = LibraryExportServer("TXT", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryExportMdExecute(Command)
	Res = LibraryExportServer("Markdown", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryExportImageExecute(Command)
	Res = LibraryExportServer("IMAGE", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryExportZipExecute(Command)
	Res = LibraryExportServer("ZIP", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryExportPackExecute(Command)
	Res = LibraryExportPackServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure LibraryDeletePackExecute(Command)
	Res = LibraryActionServer("DeletePack", ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ApplyLibraryResultClient(Res);
EndProcedure

&AtClient
Procedure SaveAiSettingsExecute(Command)
	Res = SaveAiSettingsServer(ThisObject.AiImageProvider, ThisObject.AiImageModel, ThisObject.AiImageSize,
		ThisObject.AiTimeoutSeconds, ThisObject.AiMaxAttempts, ThisObject.AiMaxBatch, ThisObject.AiCostLimit,
		ThisObject.AiExportDirectory, ThisObject.AiImageQuality, ThisObject.AiImageStyle);
	ThisObject.ContentStatus = Res.StatusText;
	If Res.Ok Then
		ApplyAiSettingsClient(Res.Settings);
		ThisObject.ProviderStatusText = Res.ProviderStatus;
		ThisObject.AiUsageText = Res.Usage;
		ThisObject.ImageProviderInput = Res.Settings.Provider;
		ThisObject.ImageModelInput = Res.Settings.Model;
		ThisObject.ImageSizeInput = Res.Settings.Size;
		SetMascotMoodClient("Happy");
	Else
		SetMascotMoodClient("Confused");
	EndIf;
EndProcedure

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
		ApplyViewAtClient(GetConversationViewServer());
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
		ApplyViewAtClient(GetConversationViewServer());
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
	ApplyWorkspaceClient(ThisObject.ActiveWorkspace);
EndProcedure

&AtClient
Procedure DiagnosticsExecute(Command)
	ThisObject.DiagnosticsInfo = GetDiagnosticsServer();
	Items.DiagnosticsInfo.Visible = Not Items.DiagnosticsInfo.Visible;
EndProcedure

#endregion

#region ClientStudio

&AtClient
Procedure ApplyWorkspaceClient(Workspace)
	If IsBlankString(Workspace) Then
		Workspace = "QuickSlop";
	EndIf;
	ThisObject.ActiveWorkspace = Workspace;
	Items.StudioQuickGroup.Visible = (Workspace = "QuickSlop");
	Items.StudioImageGroup.Visible = (Workspace = "Image");
	Items.StudioMemeGroup.Visible = (Workspace = "Meme");
	Items.StudioSocialGroup.Visible = (Workspace = "Social");
	Items.StudioCharacterGroup.Visible = (Workspace = "Character");
	Items.StudioStoryGroup.Visible = (Workspace = "Story");
	Items.StudioChaosGroup.Visible = (Workspace = "Chaos");
	Items.StudioLibraryGroup.Visible = (Workspace = "Library");
	Items.ChatGroup.Visible = (Workspace = "Chat");
	Items.SettingsGroup.Visible = (Workspace = "Settings");
	Items.AiProviderGroup.Visible = (Workspace = "Settings");
	Items.StudioResultGroup.Visible = True;
EndProcedure

&AtClient
Procedure SwitchWorkspaceClient(Workspace)
	ApplyWorkspaceClient(Workspace);
	If Workspace = "Library" Then
		RefreshLibraryClient();
	ElsIf Workspace = "Settings" Then
		LoadAiSettingsClient();
	ElsIf Workspace = "Chat" Then
		ThisObject.LastError = "";
		ApplyViewAtClient(GetConversationViewServer());
	Else
		ThisObject.ContentStatus = "Рабочая область: " + Workspace + ". Заполните поля и нажмите кнопку генерации.";
	EndIf;
EndProcedure

&AtClient
Procedure RefreshLibraryClient()
	Res = RefreshLibraryServer(ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ThisObject.LibraryList = Res.ListText;
	ThisObject.GallerySummary = GallerySummaryServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	ThisObject.ContentStatus = Res.StatusText;
EndProcedure

&AtClient
Procedure LoadAiSettingsClient()
	Res = LoadAiSettingsServer();
	ApplyAiSettingsClient(Res.Settings);
	ThisObject.ProviderStatusText = Res.ProviderStatus;
	ThisObject.AiUsageText = Res.Usage;
	ThisObject.ContentStatus = "Настройки AI загружены. Ключи хранятся только в защищённых файлах оператора и не отображаются в форме.";
EndProcedure

&AtClient
Procedure ApplyAiSettingsClient(Settings)
	ThisObject.AiImageProvider = Settings.Provider;
	ThisObject.AiImageModel = Settings.Model;
	ThisObject.AiImageSize = Settings.Size;
	ThisObject.AiTimeoutSeconds = Settings.TimeoutSeconds;
	ThisObject.AiMaxAttempts = Settings.MaxAttempts;
	ThisObject.AiMaxBatch = Settings.MaxBatch;
	ThisObject.AiCostLimit = Settings.CostLimit;
	Try
		ThisObject.AiExportDirectory = Settings.ExportDirectory;
		ThisObject.AiImageQuality = Settings.Quality;
		ThisObject.AiImageStyle = Settings.Style;
	Except
	EndTry;
EndProcedure

&AtClient
Procedure ApplyGenerationResultClient(Res)
	If Res.Success Then
		ThisObject.ContentStatus = Res.StatusText;
		ThisObject.ContentOutput = Res.Output;
		SetMascotMoodClient("Excited");
	Else
		ThisObject.ContentStatus = Res.StatusText;
		If IsBlankString(Res.Error) Then
			ThisObject.ContentOutput = Res.Output;
		Else
			ThisObject.ContentOutput = "Ошибка (" + Res.ErrorCode + "): " + Res.Error + Chars.LF + Res.Output;
		EndIf;
		SetMascotMoodClient("Confused");
	EndIf;
	If IsBlankString(Res.PreviewPath) Then
		SetPreviewPictureServer("");
	Else
		SetPreviewPictureServer(Res.PreviewPath);
	EndIf;
	ThisObject.AiUsageText = GetUsageTextServer();
	ThisObject.ProviderStatusText = GetProviderStatusServer();
EndProcedure

&AtClient
Procedure ApplyLibraryResultClient(Res)
	If Not IsBlankString(Res.ListText) Then
		ThisObject.LibraryList = Res.ListText;
	EndIf;
	If Not IsBlankString(Res.StatusText) Then
		ThisObject.ContentStatus = Res.StatusText;
	EndIf;
	ThisObject.GallerySummary = GallerySummaryServer(ThisObject.LibraryNumber, ThisObject.LibraryQuery, ThisObject.LibraryCategory, ThisObject.LibraryFavoritesOnly);
	If Res.Success Then
		If Not IsBlankString(Res.Output) Then
			ThisObject.ContentOutput = Res.Output;
		EndIf;
		SetMascotMoodClient("Happy");
	ElsIf Not IsBlankString(Res.Error) Then
		ThisObject.ContentOutput = "Ошибка (" + Res.ErrorCode + "): " + Res.Error;
	EndIf;
	If IsBlankString(Res.PreviewPath) Then
		SetPreviewPictureServer("");
	Else
		SetPreviewPictureServer(Res.PreviewPath);
	EndIf;
	ThisObject.AiUsageText = GetUsageTextServer();
EndProcedure

&AtClient
Procedure SetMascotMoodClient(ExprName)
	ThisObject.MascotExpression = ExprName;
	If ThisObject.CharacterVisibility Then
		SetMascotExpressionClient(ExprName);
	EndIf;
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
Procedure InitStudioDefaultsAtServer()
	Settings = VerityContentStudioCore.LoadSettings();
	ThisObject.MemeStyle = "absurd";
	ThisObject.MemeVariation = 0;
	ThisObject.MemeIncludeImage = False;
	ThisObject.MemeConfirmPaid = False;
	ThisObject.SocialIncludeImage = False;
	ThisObject.SocialConfirmPaid = False;
	ThisObject.CharacterAppearance = "";
	ThisObject.CharacterPersonality = "";
	ThisObject.CharacterVisualStyle = "friendly-3d";
	ThisObject.CharacterVariationKind = "portrait";
	ThisObject.CharacterIncludeImage = False;
	ThisObject.CharacterConfirmPaid = False;
	ThisObject.CharacterProfileNumber = "";
	ThisObject.StorySetting = "creative studio";
	ThisObject.StoryTone = "playful";
	ThisObject.StorySceneCount = 3;
	ThisObject.StoryIllustrateScenes = False;
	ThisObject.StoryConfirmPaid = False;
	ThisObject.ChaosVariations = 1;
	ThisObject.ChaosReroll = "";
	ThisObject.ChaosConfirmPaid = False;
	ThisObject.GallerySummary = "";
	ThisObject.VerityIdeaText = "";	ThisObject.SlopFormat = "Post";
	ThisObject.SlopLanguage = "Auto";
	ThisObject.SlopIncludeImage = True;
	ThisObject.SlopConfirmPaid = False;
	ThisObject.ImageConfirmPaid = False;
	ThisObject.SlopVariation = 0;
	ThisObject.ChaosSeed = 0;
	ThisObject.ChaosIncludeImage = True;
	ThisObject.ChaosMode = "";
	ThisObject.ImageProviderInput = Settings.ImageProvider;
	ThisObject.ImageModelInput = Settings.ImageModel;
	ThisObject.ImageSizeInput = Settings.ImageSize;
	ThisObject.ImageProgress = "Готово к генерации. OpenAI — REAL (нужен ключ оператора); Mock — только тестовый режим.";
	ThisObject.MemeLanguage = "Auto";
	ThisObject.SocialPlatform = "Telegram";
	ThisObject.SocialTone = "friendly";
	ThisObject.SocialCount = String(Settings.MaxBatch);
	ThisObject.SocialLanguage = "Auto";
	ThisObject.CharacterLanguage = "Auto";
	ThisObject.StoryGenre = "adventure";
	ThisObject.StoryLength = "short";
	ThisObject.StoryLanguage = "Auto";
	ThisObject.LibraryQuery = "";
	ThisObject.LibraryCategory = "All";
	ThisObject.LibraryFavoritesOnly = False;
	ThisObject.LibraryNumber = "";
	ThisObject.ProviderStatusText = VerityContentStudioService.ProviderStatus();
	ThisObject.AiUsageText = GetUsageTextServer();
	ApplySettingsToAttributes(Settings);
	ThisObject.ContentStatus = "AI Content Studio готова. Выберите фабрику и создайте контент. Публикация только вручную.";
	ThisObject.ContentOutput = "VERITY ALISA — AI Content Studio" + Chars.LF
		+ "Привет! Я помогу придумать идею, мем, пост, персонажа, историю и изображение." + Chars.LF
		+ "Всё сохраняется в вашей персональной библиотеке. Автопубликации в соцсети нет — только ручной экспорт." + Chars.LF
		+ "Провайдеры: OpenAI (REAL, требуется ключ) и Mock (MOCK ONLY, детерминированная проверка).";
EndProcedure

&AtServer
Procedure ApplySettingsToAttributes(Settings)
	ThisObject.AiImageProvider = Settings.ImageProvider;
	ThisObject.AiImageModel = Settings.ImageModel;
	ThisObject.AiImageSize = Settings.ImageSize;
	ThisObject.AiTimeoutSeconds = Settings.TimeoutSeconds;
	ThisObject.AiMaxAttempts = Settings.MaxAttempts;
	ThisObject.AiMaxBatch = Settings.MaxBatch;
	ThisObject.AiCostLimit = Settings.CostLimitUnits;
	ThisObject.AiExportDirectory = Settings.ExportDirectory;
	ThisObject.AiImageQuality = Settings.ImageQuality;
	ThisObject.AiImageStyle = Settings.ImageStyle;
EndProcedure

&AtServer
Function GetUsageTextServer()
	U = VerityContentStudioCore.UsageSummary();
	Return "Записей: " + String(U.Items) + " · Условных единиц: " + String(U.UsageUnits);
EndFunction

&AtServer
Function GetProviderStatusServer()
	Return VerityContentStudioService.ProviderStatus();
EndFunction

&AtServer
Function MemeStudioServer(Topic, Style, Top, Bottom, Language, Variation, IncludeImage, ConfirmPaid)
	Return VerityContentStudioService.MemeStudio(Topic, Style, Top, Bottom, Language, Variation, IncludeImage, ConfirmPaid);
EndFunction

&AtServer
Function SocialStudioServer(Platform, Topic, Tone, Count, IncludeImage, ConfirmPaid, Language)
	Return VerityContentStudioService.SocialStudio(Platform, Topic, Tone, Count, IncludeImage, ConfirmPaid, Language);
EndFunction

&AtServer
Function CharacterProfileStudioServer(Name, Appearance, Personality, VisualStyle, Setting, VariationKind, IncludeImage, ConfirmPaid, Language, VariationSeed)
	Return VerityContentStudioService.CharacterProfileStudio(Name, Appearance, Personality, VisualStyle, Setting, VariationKind, IncludeImage, ConfirmPaid, Language, VariationSeed);
EndFunction

&AtServer
Function CharacterVariationServer(ProfileNumber, VariationKind, IncludeImage, ConfirmPaid)
	Id = LibraryResolveIdServer(ProfileNumber, "", "Character", False);
	If IsBlankString(Id) Then
		Return VerityContentStudioService.Fail("InvalidSelection", "Select a character profile number first.");
	EndIf;
	Return VerityContentStudioService.CharacterVariation(Id, VariationKind, IncludeImage, ConfirmPaid);
EndFunction

&AtServer
Function StoryStudioServer(Idea, Hero, Setting, Tone, Length, SceneCount, IllustrateScenes, ConfirmPaid, Language)
	Return VerityContentStudioService.StoryStudio(Idea, Hero, Setting, Tone, Length, SceneCount, IllustrateScenes, ConfirmPaid, Language);
EndFunction

&AtServer
Function RandomChaosStudioServer(SeedValue, IncludeImage, ConfirmPaid, Variations, Reroll)
	Return VerityContentStudioService.RandomChaosStudio(SeedValue, IncludeImage, ConfirmPaid, Variations, Reroll);
EndFunction

&AtServer
Function VerityStudioSuggestionServer(Workspace)
	Return VerityContentStudioService.VerityStudioSuggestion(Workspace, 0);
EndFunction

&AtServer
Function GallerySummaryServer(NumberText, Query, Category, FavoritesOnly)
	If IsBlankString(NumberText) Or NumberText = 0 Then
		NumberText = 1;
	EndIf;
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		Return "No matching content in the selected filter. Create a pack or switch the filter.";
	EndIf;
	Rec = VerityContentStudioService.LibraryRecordById(Id);
	If Rec = Undefined Then
		Return "Selected item is unavailable.";
	EndIf;
	Fav = "no";
	If Rec.IsFavorite Then Fav = "yes"; EndIf;
	Note = "";
	If Not IsBlankString(Rec.AssetPath) Then
		Note = "Asset: " + Rec.AssetPath + " (thin-client thumbnail rendering is unavailable; use content export to open the image file)." + Chars.LF;
	EndIf;
	Return "Selected: " + Rec.Id + " | " + Rec.Title + Chars.LF
		+ "Type: " + Rec.Type + " | Category: " + Rec.Category + " | Favorite: " + Fav + " | Created: " + Rec.Created + Chars.LF
		+ "Pack: " + Rec.PackId + " | Provider: " + Rec.Provider + " / " + Rec.Model + Chars.LF + Note;
EndFunction
&AtServer
Function QuickSlopServer(Topic, FormatCode, LanguageMode)
	Return VerityContentStudioService.QuickSlop(Topic, FormatCode, LanguageMode);
EndFunction

&AtServer
Function QuickSlopStudioServer(Topic, FormatCode, LanguageMode, IncludeImage, VariationSeed, ConfirmPaid = False)
	R = VerityContentStudioService.QuickSlopStudio(Topic, FormatCode, LanguageMode, IncludeImage, VariationSeed, ConfirmPaid);
	ThisObject.ChaosMode = "QuickSlop";
	Return R;
EndFunction

&AtServer
Function ChaosGenerateServer(SeedValue, IncludeImage)
	R = VerityContentStudioService.RandomChaos(SeedValue, IncludeImage);
	Try
		ThisObject.ChaosMode = R.ChaosMode;
	Except
		ThisObject.ChaosMode = "";
	EndTry;
	Return R;
EndFunction

&AtServer
Function GenerateImageServer(Prompt, ProviderCode, ModelCode, SizeCode, ConfirmPaid = False)
	Return VerityContentStudioService.GenerateImageContent(Prompt, ProviderCode, ModelCode, SizeCode, 0, 0, ConfirmPaid);
EndFunction

&AtServer
Function CancelImageServer()
	Return VerityContentStudioService.CancelActiveGeneration();
EndFunction

&AtServer
Function MemeServer(Topic, TopText, BottomText, LanguageMode)
	Return VerityContentStudioService.MemeFactory(Topic, TopText, BottomText, LanguageMode);
EndFunction

&AtServer
Function SocialServer(Platform, Topic, Tone, Count, LanguageMode)
	Return VerityContentStudioService.SocialMediaFactory(Platform, Topic, Tone, Count, LanguageMode);
EndFunction

&AtServer
Function CharacterServer(CharacterName, Traits, Setting, LanguageMode)
	Return VerityContentStudioService.CharacterStudio(CharacterName, Traits, Setting, LanguageMode);
EndFunction

&AtServer
Function StoryServer(Genre, Hero, Premise, Length, LanguageMode)
	Return VerityContentStudioService.StoryGenerator(Genre, Hero, Premise, Length, LanguageMode);
EndFunction

&AtServer
Function RefreshLibraryServer(Query, Category, FavoritesOnly)
	R = New Structure("ListText,StatusText,Count");
	R.ListText = VerityContentStudioService.ListText(Query, Category, FavoritesOnly);
	Records = VerityContentStudioCore.SearchRecords(Query, Category, FavoritesOnly);
	R.Count = Records.Count();
	If R.Count = 0 Then
		R.StatusText = "Библиотека пуста по текущему фильтру. Создайте контент или измените поиск.";
	Else
		R.StatusText = "Библиотека: найдено записей — " + String(R.Count) + ".";
	EndIf;
	Return R;
EndFunction

&AtServer
Function ToNumberServer(NumberText)
	If TypeOf(NumberText) = Type("Number") Then
		Return NumberText;
	EndIf;
	If TypeOf(NumberText) <> Type("String") Then
		Return 0;
	EndIf;
	T = TrimAll(NumberText);
	If IsBlankString(T) Then
		Return 0;
	EndIf;
	Try
		Return Number(T);
	Except
		Return 0;
	EndTry;
EndFunction

&AtServer
Function LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly)
	N = ToNumberServer(NumberText);
	If N < 1 Then
		Return "";
	EndIf;
	Return VerityContentStudioService.RecordIdByNumber(N, Query, Category, FavoritesOnly);
EndFunction

&AtServer
Function LibraryPreviewServer(NumberText, Query, Category, FavoritesOnly)
	R = NewLibraryResult();
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		R.ErrorCode = "InvalidSelection";
		R.Error = "Выберите номер записи из списка библиотеки.";
		R.StatusText = "InvalidSelection: выберите номер записи из списка библиотеки.";
		Return R;
	EndIf;
	P = VerityContentStudioService.PreviewById(Id);
	R.Success = P.Success;
	R.ErrorCode = P.ErrorCode;
	R.Error = P.Error;
	R.StatusText = P.StatusText;
	R.Output = P.Output;
	R.PreviewPath = P.PreviewPath;
	R.ContentId = P.ContentId;
	Return R;
EndFunction

&AtServer
Function LibraryActionServer(Action, NumberText, Query, Category, FavoritesOnly)
	R = NewLibraryResult();
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		R.ErrorCode = "InvalidSelection";
		R.Error = "Выберите номер записи из списка библиотеки.";
		R.StatusText = "InvalidSelection: выберите номер записи из списка библиотеки.";
		Return R;
	EndIf;
	Rec = VerityContentStudioService.LibraryRecordById(Id);
	If Action = "Favorite" Then
		A = VerityContentStudioService.ToggleFavorite(Id);
		R.Success = A.Success;
		R.ErrorCode = A.ErrorCode;
		R.Error = A.Error;
		R.StatusText = A.StatusText;
		R.ContentId = A.ContentId;
		R.Output = VerityContentStudioService.FormatRecordText(VerityContentStudioService.LibraryRecordById(Id));
		R.PreviewPath = VerityContentStudioCore.AssetFullPath(Rec.AssetPath);
	ElsIf Action = "Regenerate" Then
		A = VerityContentStudioService.Regenerate(Id, "");
		R.Success = A.Success;
		R.ErrorCode = A.ErrorCode;
		R.Error = A.Error;
		R.StatusText = A.StatusText;
		R.ContentId = A.ContentId;
		R.Output = A.Output;
		R.PreviewPath = A.PreviewPath;
		If Not A.Success Then
			R.Output = "Ошибка (" + A.ErrorCode + "): " + A.Error + Chars.LF + A.Output;
		EndIf;
	ElsIf Action = "DeletePack" Then
		A = VerityContentStudioService.DeletePack(Id);
		R.Success = A.Success;
		R.ErrorCode = A.ErrorCode;
		R.Error = A.Error;
		R.StatusText = A.StatusText;
		R.ContentId = A.ContentId;
	ElsIf Action = "Delete" Then
		A = VerityContentStudioService.DeleteContent(Id);
		R.Success = A.Success;
		R.ErrorCode = A.ErrorCode;
		R.Error = A.Error;
		R.StatusText = A.StatusText;
		R.ContentId = A.ContentId;
	Else
		R.ErrorCode = "UnknownAction";
		R.Error = "Неизвестное действие библиотеки.";
		R.StatusText = "UnknownAction: действие не поддерживается.";
		Return R;
	EndIf;
	L = RefreshLibraryServer(Query, Category, FavoritesOnly);
	R.ListText = L.ListText;
	Return R;
EndFunction

&AtServer
Function NewLibraryResult()
	R = New Structure;
	R.Insert("Success", False);
	R.Insert("ErrorCode", "");
	R.Insert("Error", "");
	R.Insert("StatusText", "");
	R.Insert("Output", "");
	R.Insert("PreviewPath", "");
	R.Insert("ContentId", "");
	R.Insert("ListText", "");
	Return R;
EndFunction

&AtServer
Function LibraryCopyServer(NumberText, Query, Category, FavoritesOnly)
	R = NewLibraryResult();
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		R.ErrorCode = "InvalidSelection";
		R.Error = "Выберите номер записи из списка библиотеки.";
		R.StatusText = "InvalidSelection: выберите номер записи из списка библиотеки.";
		Return R;
	EndIf;
	Rec = VerityContentStudioService.LibraryRecordById(Id);
	R.Success = True;
	R.ContentId = Id;
	R.Output = Rec.Body;
	R.StatusText = "Текст записи " + Id + " показан в поле результата. Выделите и скопируйте (Ctrl+C) или используйте экспорт TXT/Markdown.";
	Return R;
EndFunction

&AtServer
Function LibraryExportServer(FormatCode, NumberText, Query, Category, FavoritesOnly)
	R = NewLibraryResult();
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		R.ErrorCode = "InvalidSelection";
		R.Error = "Выберите номер записи из списка библиотеки.";
		R.StatusText = "InvalidSelection: выберите номер записи из списка библиотеки.";
		Return R;
	EndIf;
	E = VerityContentStudioService.ExportContent(Id, FormatCode);
	R.Success = E.Success;
	R.ErrorCode = E.ErrorCode;
	R.Error = E.Error;
	R.StatusText = E.StatusText;
	R.ContentId = E.ContentId;
	If E.Success Then
		R.Output = "Экспорт " + E.ExportFormat + " сохранён: " + E.ExportedPath;
	Else
		R.Output = "Ошибка экспорта (" + E.ErrorCode + "): " + E.Error;
	EndIf;
	L = RefreshLibraryServer(Query, Category, FavoritesOnly);
	R.ListText = L.ListText;
	Return R;
EndFunction

&AtServer
Function LibraryExportPackServer(NumberText, Query, Category, FavoritesOnly)
	R = NewLibraryResult();
	Id = LibraryResolveIdServer(NumberText, Query, Category, FavoritesOnly);
	If IsBlankString(Id) Then
		R.ErrorCode = "InvalidSelection";
		R.StatusText = "InvalidSelection: select a content item in the library list.";
		Return R;
	EndIf;
	E = VerityContentStudioService.ExportPackZip(Id);
	R.Success = E.Success;
	R.ErrorCode = E.ErrorCode;
	R.Error = E.Error;
	R.StatusText = E.StatusText;
	R.ContentId = E.ContentId;
	If E.Success Then
		R.Output = "ZIP content pack exported: " + E.ExportedPath;
	Else
		R.Output = "Export error (" + E.ErrorCode + "): " + E.Error;
	EndIf;
	L = RefreshLibraryServer(Query, Category, FavoritesOnly);
	R.ListText = L.ListText;
	Return R;
EndFunction

&AtServer
Function LoadAiSettingsServer()
	Settings = VerityContentStudioCore.LoadSettings();
	R = New Structure("Settings,ProviderStatus,Usage");
	Out = New Structure("Provider,Model,Size,TimeoutSeconds,MaxAttempts,MaxBatch,CostLimit,ExportDirectory,Quality,Style");
	Out.Provider = Settings.ImageProvider;
	Out.Model = Settings.ImageModel;
	Out.Size = Settings.ImageSize;
	Out.TimeoutSeconds = Settings.TimeoutSeconds;
	Out.MaxAttempts = Settings.MaxAttempts;
	Out.MaxBatch = Settings.MaxBatch;
	Out.CostLimit = Settings.CostLimitUnits;
	Out.ExportDirectory = Settings.ExportDirectory;
	Out.Quality = Settings.ImageQuality;
	Out.Style = Settings.ImageStyle;
	R.Settings = Out;
	R.ProviderStatus = VerityContentStudioService.ProviderStatus();
	R.Usage = GetUsageTextServer();
	Return R;
EndFunction

&AtServer
Function SaveAiSettingsServer(Provider, Model, Size, TimeoutSeconds, MaxAttempts, MaxBatch, CostLimit, ExportDirectory = "", Quality = "", Style = "")
	R = New Structure;
	R.Insert("Ok", False);
	R.Insert("StatusText", "");
	R.Insert("Settings", Undefined);
	R.Insert("ProviderStatus", "");
	R.Insert("Usage", "");
	RawProvider = "";
	If TypeOf(Provider) = Type("String") Then
		RawProvider = TrimAll(Provider);
	EndIf;
	P = VerityContentStudioCore.NormalizeProvider(RawProvider);
	If Not IsBlankString(RawProvider) And IsBlankString(P) Then
		R.StatusText = "UnsupportedProvider: поддерживаются только OpenAI и Mock.";
		Return R;
	EndIf;
	Saved = VerityContentStudioCore.SaveSettings(P, Model, Size, TimeoutSeconds, MaxAttempts, MaxBatch, CostLimit, ExportDirectory, Quality, Style);
	Out = New Structure("Provider,Model,Size,TimeoutSeconds,MaxAttempts,MaxBatch,CostLimit,ExportDirectory,Quality,Style");
	Out.Provider = Saved.ImageProvider;
	Out.Model = Saved.ImageModel;
	Out.Size = Saved.ImageSize;
	Out.TimeoutSeconds = Saved.TimeoutSeconds;
	Out.MaxAttempts = Saved.MaxAttempts;
	Out.MaxBatch = Saved.MaxBatch;
	Out.CostLimit = Saved.CostLimitUnits;
	Out.ExportDirectory = Saved.ExportDirectory;
	Out.Quality = Saved.ImageQuality;
	Out.Style = Saved.ImageStyle;
	R.Ok = True;
	R.Settings = Out;
	R.ProviderStatus = VerityContentStudioService.ProviderStatus();
	R.Usage = GetUsageTextServer();
	R.StatusText = "Настройки AI сохранены: " + Out.Provider + " / " + Out.Model + " / " + Out.Size + ". Лимит стоимости: " + String(Out.CostLimit) + ".";
	Return R;
EndFunction

&AtServer
Procedure SetPreviewPictureServer(Path)
	Try
		If Not IsBlankString(Path) Then
			F = New File(Path);
			If F.Exists() Then
				Items.ContentPreview.Picture = New Picture(Path);
				Return;
			EndIf;
		EndIf;
	Except
		// Invalid or unavailable image is not fatal: keep the native form usable.
	EndTry;
	Try
		Items.ContentPreview.Picture = PictureLib.VerityMascotCompanion;
	Except
	EndTry;
EndProcedure
&AtServer
Function GreetingText()
	Return "VERITY: Привет, habibi! Я твоя творческая напарница: придумаю идею, мем, пост, персонажа или историю. Публикуем только вручную — так надёжнее!";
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
	NormExpression = VerityMascotCatalog.NormalizeExpression(State.Expression);
	StatusText = "Настроение: " + State.Mood + "  ·  Выражение: " + NormExpression;
	V = New Structure;
	V.Insert("HistoryText", Text);
	V.Insert("BubbleVerity", BubbleVerity);
	V.Insert("BubbleUser", BubbleUser);
	V.Insert("StatusText", StatusText);
	V.Insert("ListText", BuildConversationListText());
	V.Insert("Expression", NormExpression);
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
		+ "AI Content Studio: локальные фабрики + OpenAI/Mock image provider" + Chars.LF
		+ "Платформа: 8.3.27.1859 · Нативный 1C · Без автопубликации";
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
	Items.MascotFallback.Visible = False;
	Items.MascotPicture.Visible = False;
	If ThisObject.CharacterVisibility Then
		SetMascotExpressionClient(View.Expression);
	EndIf;
	Items.MascotBox.Visible = ThisObject.CharacterVisibility;
	Items.StatusBox.Visible = ThisObject.ShowStatus;
EndProcedure

&AtClient
Procedure SetMascotExpressionClient(ExprName)
	Items.MascotFallback.Visible = False;
	Items.MascotPicture.Visible = True;
	Try
		If ExprName = "Happy" Or ExprName = "Wholesome" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodHappy;
		ElsIf ExprName = "Excited" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodExcited;
		ElsIf ExprName = "Curious" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodCurious;
		ElsIf ExprName = "Thinking" Or ExprName = "Genius" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodThinking;
		ElsIf ExprName = "Confused" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodConfused;
		ElsIf ExprName = "Smug" Or ExprName = "Suspicious" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodSmug;
		ElsIf ExprName = "Laughing" Or ExprName = "Chaos" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodLaughing;
		ElsIf ExprName = "Sleepy" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodSleepy;
		ElsIf ExprName = "Surprised" Or ExprName = "Shocked" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodSurprised;
		ElsIf ExprName = "Mischievous" Or ExprName = "EvilGrin" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodMischievous;
		ElsIf ExprName = "Sad" Or ExprName = "Offended" Then
			Items.MascotPicture.Picture = PictureLib.VerityMoodSad;
		Else
			Items.MascotPicture.Picture = PictureLib.VerityMoodIdle;
		EndIf;
		Items.MascotPicture.Visible = True;
		Items.MascotFallback.Visible = False;
	Except
		// Artwork is optional. Keep the native form usable when the asset pack is absent or incomplete.
		Items.MascotPicture.Visible = False;
		Items.MascotFallback.Visible = True;
	EndTry;
EndProcedure

#endregion
