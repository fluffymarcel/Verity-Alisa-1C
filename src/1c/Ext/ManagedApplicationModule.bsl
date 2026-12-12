#region Program

Procedure OnStart()

	// VERITY ALISA AI Startup Initialisation
	// Powered by 1C x DeepSeek x Kimi
	// Constants are initialised on the server: this module runs in the
	// thin-client context, where the Constants manager is not available.
	VerityStartup.InitializeDefaults();

EndProcedure

Procedure OnExit()
	// Cleanup on exit
EndProcedure

#endregion
