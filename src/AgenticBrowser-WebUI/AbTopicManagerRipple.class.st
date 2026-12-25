"
I am the Ripple WebSocket endpoint for the Agentic Browser web UI.

Responsibility:
- I handle one WebSocket client connection per instance.
- I dispatch request messages to reply handlers (/topics/list, /topics/select, etc.).
- I dispatch send messages to one-way handlers (/messages/getAll, /prompt/send, etc.).
- I push real-time topic events (messageAdded, statusChanged, etc.) to the client via server-send.
- I subscribe to ALL events for ALL topics at connect time and when new topics are added.
  All connected clients receive messageAdded, statusChanged, modelChanged, modeChanged,
  commandsChanged, goalChanged, critReviewFinished, topicAdded, and topicRemoved for every topic
  (broadcast model).

Public API and Key Messages:
- AbTopicManagerRipple class>>roomName - 'agentic-browser' room identifier
- AbTopicManagerRipple class>>startWebUIServer - Start RpServer and register this room
- #topicManager: - Inject a test AbTopicManager (defaults to AbTopicManager default)
- #webSocket: - Sets socket and activates AbTopicManager subscription (call after topicManager:)
- #unregistered - Unsubscribes all announcer subscriptions (called by RpWebSocketBaseHandler on disconnect)
- /crit/start - Request. Replies {ok: true} once validation passes, then starts crit review for a topic and
  later pushes critReviewStarted or critReviewFailed to this client.
- critReviewFinished - Pushed to all clients when a crit review Finish is delivered to a topic
  (approved, or unresolved once its prompt is sent), with topicId, kind, and unresolvedCount.
- /workingDirectories/list - Lists immediate subfolders of the agentic-browser root (excluding
  reserved 'topic-template', 'screenshots', and any name starting with '_') with creation/modification timestamps.
- /topics/create - Accepts optional 'workingDirectory' (a plain relative folder name) and
  'checkExistingDirectory' (default false) body keys. When 'checkExistingDirectory' is true and
  the folder already exists, creation fails with a FOLDER_EXISTS-equivalent error (code 10009);
  otherwise an existing folder is reused and a missing one is created and seeded from
  the topic-template. Invalid/reserved folder names fail with code 10010.

Internal Representation:
- topicManager - The AbTopicManager used; defaults to AbTopicManager default
- workingDirectoriesRootDirectory - Root directory for /workingDirectories/list; defaults to
  AbSettings defaultAgenticBrowserRootDirectory (overridable for test isolation)
"
Class {
	#name : 'AbTopicManagerRipple',
	#superclass : 'RpRipple',
	#instVars : [
		'topicManager',
		'workingDirectoriesRootDirectory'
	],
	#category : 'AgenticBrowser-WebUI',
	#package : 'AgenticBrowser-WebUI'
}

{ #category : 'actions' }
AbTopicManagerRipple class >> startWebUIServer [
	<script>
	RpServer default start.
	self putRouteToDefaultServer
]


{ #category : 'accessing' }
AbTopicManagerRipple class >> roomName [

	^ 'agentic-browser'
]

{ #category : 'accessing' }
AbTopicManagerRipple >> topicManager [

	^ topicManager ifNil: [ topicManager := AbTopicManager default ]
]

{ #category : 'accessing' }
AbTopicManagerRipple >> topicManager: aManager [

	topicManager := aManager
]

{ #category : 'accessing' }
AbTopicManagerRipple >> workingDirectoriesRootDirectory [

	^ workingDirectoriesRootDirectory ifNil: [ AbSettings defaultAgenticBrowserRootDirectory ]
]

{ #category : 'accessing' }
AbTopicManagerRipple >> workingDirectoriesRootDirectory: aFileReference [

	workingDirectoriesRootDirectory := aFileReference
]

{ #category : 'accessing' }
AbTopicManagerRipple >> webSocket: aWebSocket [

	super webSocket: aWebSocket.
	self subscribeToTopicManager
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToTopicManager [

	AbTopicManager announcer weak
		when: AbTopicManagerLoaded
		do: [ :ann | self onTopicManagerLoaded: ann ]
		for: self.
	self subscribeToTopicManagerEvents
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToTopicManagerEvents [

	self topicManager announcer
		when: AbTopicAdded
		do: [ :ann | self onTopicAdded: ann topic ]
		for: self.
	self topicManager announcer
		when: AbTopicRemoved
		do: [ :ann | self onTopicRemoved: ann topic ]
		for: self.
	self topicManager topics do: [ :each | self subscribeToTopic: each ]
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToTopic: aTopic [

	self subscribeToConversationEventsOf: aTopic.
	self subscribeToAgentOptionEventsOf: aTopic.
	self subscribeToCritEventsOf: aTopic
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToConversationEventsOf: aTopic [

	aTopic announcer
		when: AbTopicStatusChanged
		do: [ :ann | self onStatusChanged: ann ]
		for: self.
	aTopic announcer
		when: AbMessageAdded
		do: [ :ann | self onMessageAdded: ann ]
		for: self.
	aTopic announcer
		when: AbTopicGoalChanged
		do: [ :ann | self onGoalChanged: ann ]
		for: self
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToAgentOptionEventsOf: aTopic [

	aTopic announcer
		when: AbTopicCurrentModelChanged
		do: [ :ann | self onModelChanged: ann ]
		for: self.
	aTopic announcer
		when: AbTopicCurrentModeChanged
		do: [ :ann | self onModeChanged: ann ]
		for: self.
	aTopic announcer
		when: AbTopicAvailableCommandsChanged
		do: [ :ann | self onCommandsChanged: ann ]
		for: self
]

{ #category : 'private' }
AbTopicManagerRipple >> subscribeToCritEventsOf: aTopic [

	aTopic announcer
		when: AbCritReviewFinished
		do: [ :ann | self onCritReviewFinished: ann ]
		for: self
]

{ #category : 'lifecycle' }
AbTopicManagerRipple >> unregistered [

	super unregistered.
	AbTopicManager announcer unsubscribe: self.
	self topicManager announcer unsubscribe: self.
	self topicManager topics do: [ :each | each announcer unsubscribe: self ]
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onTopicManagerLoaded: ann [

	self topicManager announcer unsubscribe: self.
	self topicManager topics do: [ :each | each announcer unsubscribe: self ].
	self topicManager: ann topicManager.
	self subscribeToTopicManagerEvents
]

{ #category : 'signaling' }
AbTopicManagerRipple >> critReviewNotAvailableError: aReasonString [

	^ (RpError application: 'Crit review not available: ' , aReasonString code: 10011) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> critReviewInvalidHostError: aHostString [

	^ (RpError
		   application: 'Invalid crit review host: ' , aHostString asString
		   code: 10012) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> topicNotFoundError: aTopicId [

	^ (RpError application: 'Topic not found: ' , aTopicId code: 10001) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> topicBusyError: aTopicId [

	^ (RpError application: 'Topic is busy: ' , aTopicId code: 10002) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> noPendingApprovalError: aTopicId [

	^ (RpError application: 'No pending approval for topic: ' , aTopicId code: 10003) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> invalidOptionError: anOptionId [

	^ (RpError application: 'Invalid optionId: ' , anOptionId printString code: 10004) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> createTopicFailedError: aReason [

	^ (RpError application: 'Failed to create topic: ' , aReason code: 10005) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> saveFailedError: aReason [

	^ (RpError application: 'Failed to save: ' , aReason code: 10006) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> workingDirectoryAlreadyExistsError: aDirName [

	^ (RpError application: 'Working directory already exists: ' , aDirName code: 10009) signal
]

{ #category : 'signaling' }
AbTopicManagerRipple >> invalidWorkingDirectoryNameError: aDirName [

	^ (RpError application: 'Invalid working directory name: ' , aDirName code: 10010) signal
]

{ #category : 'json' }
AbTopicManagerRipple >> topicJson: aTopic [

	^ Dictionary new
		  at: 'topicId' put: aTopic topicId;
		  at: 'title' put: aTopic title;
		  at: 'name' put: (aTopic name ifNil: [ '' ]);
		  at: 'status' put: aTopic status asString;
		  at: 'agentArguments' put: aTopic agentArguments;
		  at: 'goal' put: (aTopic topicGoal description ifNil: [ '' ]);
		  at: 'currentModel' put: (aTopic currentModel ifNil: [ '' ]);
		  at: 'currentMode' put: (aTopic currentMode ifNil: [ '' ]);
		  at: 'lastUpdated' put: (aTopic lastUpdated ifNil: [ '' ] ifNotNil: [ :d | d printString ]);
		  at: 'workingDirectoryPath' put: aTopic workingDirectoryPath;
		  at: 'critReviewAvailable' put: aTopic critDaemon isAvailable;
		  yourself
]

{ #category : 'json' }
AbTopicManagerRipple >> messageJson: aMessage [

	| type |
	type := aMessage isThink
		        ifTrue: [ 'think' ]
		        ifFalse: [
			        aMessage isAiPermission
				        ifTrue: [ 'aiPermission' ]
				        ifFalse: [
					        aMessage isExportApproval
						        ifTrue: [ 'exportApproval' ]
						        ifFalse: [ 'normal' ] ] ].
	^ Dictionary new
		  at: 'id' put: aMessage id;
		  at: 'sender' put: aMessage sender asString;
		  at: 'text' put: aMessage text;
		  at: 'type' put: type;
		  at: 'approvalOptions' put: (self approvalOptionsJson: aMessage approvalOptions);
		  at: 'approvalOption' put: aMessage approvalOption;
		  at: 'lastUpdated' put: (aMessage lastUpdated ifNil: [ '' ] ifNotNil: [ :d | d printString ]);
		  yourself
]

{ #category : 'json' }
AbTopicManagerRipple >> approvalOptionsJson: aCollectionOrNil [

	aCollectionOrNil ifNil: [ ^ #() ].
	^ aCollectionOrNil asArray collect: [ :assoc |
		  Dictionary new
			  at: 'label' put: assoc key;
			  at: 'optionId' put: assoc value;
			  yourself ]
]

{ #category : 'json' }
AbTopicManagerRipple >> modelOptionsJson: aTopic [

	^ aTopic modelConfigOption ifNotNil: [ :opt | opt asDictionary ]
]

{ #category : 'json' }
AbTopicManagerRipple >> modeOptionsJson: aTopic [

	^ aTopic modeConfigOption ifNotNil: [ :opt | opt asDictionary ]
]

{ #category : 'json' }
AbTopicManagerRipple >> commandsJson: aTopic [

	^ aTopic availableCommands ifNil: [ #() ] ifNotNil: [ :cmds |
		  cmds collect: [ :cmd | cmd asDictionary ] ]
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleRequest: aMessage [

	aMessage address = '/agents/list' ifTrue: [ ^ self handleListAgents: aMessage ].
	aMessage address = '/topics/list' ifTrue: [ ^ self handleListTopics: aMessage ].
	aMessage address = '/topics/create' ifTrue: [ ^ self handleCreateTopic: aMessage ].
	aMessage address = '/workingDirectories/list' ifTrue: [ ^ self handleListWorkingDirectories: aMessage ].
	aMessage address = '/topic/setTitle' ifTrue: [ ^ self handleRenameTopic: aMessage ].
	aMessage address = '/topic/delete' ifTrue: [ ^ self handleDeleteTopic: aMessage ].
	aMessage address = '/topic/setAgent' ifTrue: [ ^ self handleSetAgent: aMessage ].
	aMessage address = '/topic/setGoal' ifTrue: [ ^ self handleSetGoal: aMessage ].
	aMessage address = '/topic/setModel' ifTrue: [ ^ self handleSetModel: aMessage ].
	aMessage address = '/topic/setMode' ifTrue: [ ^ self handleSetMode: aMessage ].
	aMessage address = '/topic/copy' ifTrue: [ ^ self handleCopyTopic: aMessage ].
	aMessage address = '/topic/select' ifTrue: [ ^ self handleSelectTopic: aMessage ].
	aMessage address = '/topic/getSettings' ifTrue: [ ^ self handleGetSettings: aMessage ].
	aMessage address = '/topic/setSettings' ifTrue: [ ^ self handleSetSettings: aMessage ].
	aMessage address = '/app/save' ifTrue: [ ^ self handleSaveApp: aMessage ].
	aMessage address = '/crit/start' ifTrue: [ ^ self handleStartCritReview: aMessage ].
	(RpError general: 'Unknown address: ' , aMessage address) signal
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleListAgents: aMessage [

	self webSocket
		sendReply: (Dictionary new at: 'agents' put: AbSettings default codingAgents; yourself)
		for: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleListTopics: aMessage [

	| topicsJson |
	topicsJson := self topicManager topics collect: [ :t | self topicJson: t ].
	self webSocket
		sendReply: (Dictionary new at: 'topics' put: topicsJson asArray; yourself)
		for: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleCreateTopic: aMessage [

	| body topic workingDirectoryPath |
	body := aMessage body.
	"resolveWorkingDirectoryPath:checkExistingDirectory: raises the specific 10009/10010 RpErrors
	 and must stay outside the on: Error handler below, which rewraps any other creation failure
	 as 10006."
	workingDirectoryPath := (body at: 'workingDirectory' ifAbsent: [ nil ]) ifNotNil: [ :dirName |
		self
			resolveWorkingDirectoryPath: dirName
			checkExistingDirectory: (body at: 'checkExistingDirectory' ifAbsent: [ false ]) ].
	[ topic := self createTopicFrom: body workingDirectoryPath: workingDirectoryPath ]
		on: Error
		do: [ :e | self createTopicFailedError: e messageText ].
	self webSocket
		sendReply: (Dictionary new at: 'topicId' put: topic topicId; yourself)
		for: aMessage
]

{ #category : 'private' }
AbTopicManagerRipple >> createTopicFrom: body workingDirectoryPath: workingDirectoryPath [

	| topic |
	topic := AbTopic new.
	topic title: (body at: 'title' ifAbsent: [ 'Untitled' ]).
	(body at: 'agentArguments' ifAbsent: [ nil ]) ifNotNil: [ :args |
		topic agentArguments: args asArray ].
	workingDirectoryPath ifNotNil: [
		topic workingDirectoryPath: workingDirectoryPath fullName.
		topic workingDirectory ensureExists ].
	self topicManager addTopic: topic.
	^ topic
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleListWorkingDirectories: aMessage [

	| root folders |
	root := self workingDirectoriesRootDirectory.
	folders := root exists
		ifTrue: [
			(root children select: [ :each | each isDirectory ])
				reject: [ :each | self isReservedWorkingDirectoryName: each basename ] ]
		ifFalse: [ #() ].
	self webSocket
		sendReply: (Dictionary new
			at: 'workingDirectories' put: (folders collect: [ :each | self workingDirectoryJson: each ]) asArray;
			yourself)
		for: aMessage
]

{ #category : 'private' }
AbTopicManagerRipple >> resolveWorkingDirectoryPath: aDirName checkExistingDirectory: aBoolean [

	| target |
	self validateWorkingDirectoryName: aDirName.
	target := self workingDirectoriesRootDirectory / aDirName.
	(target fullName beginsWith: self workingDirectoriesRootDirectory fullName)
		ifFalse: [ self invalidWorkingDirectoryNameError: aDirName ].
	(target exists and: [ aBoolean ]) ifTrue: [ self workingDirectoryAlreadyExistsError: aDirName ].
	^ target
]

{ #category : 'private' }
AbTopicManagerRipple >> validateWorkingDirectoryName: aDirName [

	(self isInvalidWorkingDirectoryName: aDirName)
		ifTrue: [ self invalidWorkingDirectoryNameError: aDirName ]
]

{ #category : 'private' }
AbTopicManagerRipple >> isInvalidWorkingDirectoryName: aDirName [

	| trimmedName |
	trimmedName := aDirName trimBoth.
	(trimmedName isEmpty or: [ trimmedName = '.' ]) ifTrue: [ ^ true ].
	(#( '..' '/' '\' ) anySatisfy: [ :each | aDirName includesSubstring: each ]) ifTrue: [ ^ true ].
	aDirName asFileReference isAbsolute ifTrue: [ ^ true ].
	^ self isReservedWorkingDirectoryName: aDirName
]

{ #category : 'private' }
AbTopicManagerRipple >> isReservedWorkingDirectoryName: aString [

	^ (aString beginsWith: '_') or: [
		  { AbTopicTemplateDirectory reservedFolderName. AbScreenshotAttachment reservedFolderName }
			  includes: aString ]
]

{ #category : 'json' }
AbTopicManagerRipple >> workingDirectoryJson: aFileReference [

	^ Dictionary new
		  at: 'name' put: aFileReference basename;
		  at: 'createdAt' put: aFileReference creationTime printString;
		  at: 'modifiedAt' put: aFileReference modificationTime printString;
		  yourself
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleRenameTopic: aMessage [

	| body topicId topic |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	topic title: (body at: 'title').
	self replyOkFor: aMessage.
	self publishTopicsUpdated
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleDeleteTopic: aMessage [

	| topicId topic |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	topic isWorking ifTrue: [ self topicBusyError: topicId ].
	self topicManager removeTopic: topic.
	self replyOkFor: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleGetSettings: aMessage [

	| topicId topic settings |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	settings := Dictionary new.
	self topicSettingKeys do: [ :key |
		settings at: key put: (topic settings perform: key asSymbol) ].
	self webSocket
		sendReply: (Dictionary new
			at: 'settings' put: settings;
			yourself)
		for: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSetSettings: aMessage [

	| body topicId topic settings |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	settings := body at: 'settings'.
	self topicSettingKeys do: [ :key |
		settings at: key ifPresent: [ :value |
			topic settings perform: key asSymbol asMutator with: value ] ].
	self replyOkFor: aMessage
]

{ #category : 'private' }
AbTopicManagerRipple >> topicSettingKeys [
	"Topic settings exposed to the web UI via /topic/getSettings and /topic/setSettings.
	initialPromptSkill comes after the legacy useStBuddySkillOnInitialPrompt so that a custom skill sent together with it is not overwritten on set."

	^ #( 'useCommandOnGoalSet' 'goalSetCommand' 'useDefaultMcpServers'
	     'aiPermissionWaitTimeoutSeconds' 'aiPermissionTimeoutOption'
	     'useStBuddySkillOnInitialPrompt' 'initialPromptSkill' )
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSetAgent: aMessage [

	| body topicId topic |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	topic isWorking ifTrue: [ self topicBusyError: topicId ].
	topic agentArguments: (body at: 'agentArguments') asArray.
	self replyOkFor: aMessage.
	self publishTopicsUpdated
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSetGoal: aMessage [

	| body topicId topic |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	topic goalDescription: (body at: 'goal').
	self replyOkFor: aMessage.
	self publishTopicsUpdated
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSetModel: aMessage [

	self
		applyConfigOption: [ :t | t modelConfigOption ]
		from: aMessage
		noConfigError: 10007
		label: 'model'
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSetMode: aMessage [

	self
		applyConfigOption: [ :t | t modeConfigOption ]
		from: aMessage
		noConfigError: 10008
		label: 'mode'
]

{ #category : 'private' }
AbTopicManagerRipple >> applyConfigOption: aBlock from: aMessage noConfigError: anErrorCode label: aLabel [

	| body topicId topic configOption |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	configOption := aBlock value: topic.
	configOption ifNil: [
		^ (RpError application: 'No ' , aLabel , ' config available for: ' , topicId code: anErrorCode) signal ].
	topic setConfigOptionId: configOption id value: (body at: 'optionId').
	self replyOkFor: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleCopyTopic: aMessage [

	| topicId topic newTopic |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	newTopic := topic copyForNewSession.
	self topicManager addTopic: newTopic.
	self webSocket
		sendReply: (Dictionary new at: 'topicId' put: newTopic topicId; yourself)
		for: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSaveApp: aMessage [

	[ self topicManager save ]
		on: Error
		do: [ :e | self saveFailedError: e messageText ].
	self replyOkFor: aMessage
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleSelectTopic: aMessage [

	| topicId topic |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	self replyOkFor: aMessage.
	self pushCurrentTopicViewState: topic
]

{ #category : 'request handling' }
AbTopicManagerRipple >> pushCurrentTopicViewState: aTopic [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'commandsChanged';
		 at: 'topicId' put: aTopic topicId;
		 at: 'commands' put: (self commandsJson: aTopic);
		 yourself).
	self pushToClient: (Dictionary new
		 at: 'event' put: 'modelChanged';
		 at: 'topicId' put: aTopic topicId;
		 at: 'options' put: (self modelOptionsJson: aTopic);
		 yourself).
	self pushToClient: (Dictionary new
		 at: 'event' put: 'modeChanged';
		 at: 'topicId' put: aTopic topicId;
		 at: 'options' put: (self modeOptionsJson: aTopic);
		 yourself)
]

{ #category : 'send handling' }
AbTopicManagerRipple >> handleSend: aMessage [

	aMessage address = '/messages/getAll' ifTrue: [ ^ self handleGetAllMessages: aMessage ].
	aMessage address = '/prompt/send' ifTrue: [ ^ self handleSendPrompt: aMessage ].
	aMessage address = '/prompt/cancel' ifTrue: [ ^ self handleCancelPrompt: aMessage ].
	aMessage address = '/approval/resolve' ifTrue: [ ^ self handleResolveApproval: aMessage ].
	(RpError general: 'Unknown address: ' , aMessage address) signal
]

{ #category : 'request handling' }
AbTopicManagerRipple >> handleStartCritReview: aMessage [

	| body topicId topic host daemon |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	host := body at: 'host'.
	(AbCritDaemon isValidReviewHost: host) ifFalse: [
		self critReviewInvalidHostError: host ].
	daemon := topic critDaemon.
	daemon refusalReasonOnStart ifNotNil: [ :reason | self critReviewNotAvailableError: reason ].
	self replyOkFor: aMessage.
	[ daemon
		startReviewForHost: host
		ifStarted: [ :url :port | self pushCritReviewStarted: topic port: port url: url ]
		ifFailed: [ :reason | self pushCritReviewFailed: topic reason: reason ] ] fork
]

{ #category : 'private' }
AbTopicManagerRipple >> replyOkFor: aMessage [

	self webSocket sendReply: (Dictionary new at: 'ok' put: true; yourself) for: aMessage
]

{ #category : 'private' }
AbTopicManagerRipple >> pushCritReviewStarted: aTopic port: anInteger url: aString [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'critReviewStarted';
		 at: 'topicId' put: aTopic topicId;
		 at: 'port' put: anInteger;
		 at: 'url' put: aString;
		 yourself)
]

{ #category : 'private' }
AbTopicManagerRipple >> pushCritReviewFailed: aTopic reason: aString [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'critReviewFailed';
		 at: 'topicId' put: aTopic topicId;
		 at: 'reason' put: aString;
		 yourself)
]

{ #category : 'send handling' }
AbTopicManagerRipple >> handleGetAllMessages: aMessage [

	| topicId topic chunkSize messages |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	chunkSize := 20.
	messages := topic messages asArray.
	messages
		ifEmpty: [
			self pushToClient: (Dictionary new
				 at: 'event' put: 'messages';
				 at: 'messages' put: #();
				 at: 'done' put: true;
				 yourself) ].
	messages ifNotEmpty: [
		1 to: messages size by: chunkSize do: [ :start |
		| chunk done |
		chunk := messages copyFrom: start to: (start + chunkSize - 1 min: messages size).
		done := (start + chunkSize - 1) >= messages size.
		self pushToClient: (Dictionary new
			 at: 'event' put: 'messages';
			 at: 'messages' put: (chunk collect: [ :m | self messageJson: m ]);
			 at: 'done' put: done;
			 yourself) ] ]
]

{ #category : 'send handling' }
AbTopicManagerRipple >> handleSendPrompt: aMessage [

	| body topicId topic text |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	text := body at: 'text'.
	topic sendPrompt: text
]

{ #category : 'send handling' }
AbTopicManagerRipple >> handleCancelPrompt: aMessage [

	| topicId topic |
	topicId := aMessage body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	topic cancelPrompt
]

{ #category : 'send handling' }
AbTopicManagerRipple >> handleResolveApproval: aMessage [
	"messageId is optional: clients that send it answer the request they show;
	others answer the current pending request (see AbTopicApprovalInteractor>>pendingApprovalMessage)."

	| body topicId topic approvalInteractor optionId pending |
	body := aMessage body.
	topicId := body at: 'topicId'.
	topic := self topicManager at: topicId.
	topic ifNil: [ self topicNotFoundError: topicId ].
	approvalInteractor := topic approvalInteractor.
	pending := (body at: 'messageId' ifAbsent: [ nil ])
		           ifNil: [ approvalInteractor pendingApprovalMessage ]
		           ifNotNil: [ :messageId | approvalInteractor pendingApprovalMessageWithId: messageId ].
	pending ifNil: [ self noPendingApprovalError: topicId ].
	optionId := (body at: 'optionId') asSymbol.
	(pending approvalOptions anySatisfy: [ :assoc | assoc value = optionId ])
		ifFalse: [ self invalidOptionError: optionId ].
	approvalInteractor resolveApproval: pending withOptionId: optionId
]

{ #category : 'private' }
AbTopicManagerRipple >> logger [

	^ AbLocalLogger new
]

{ #category : 'private' }
AbTopicManagerRipple >> pushToClient: aBody [

	[ self send: aBody to: #serverEventPushed ]
		on: Error
		do: [ :e |
			self logger warn: { self class name. #pushToClient. e messageText }.
			self unregistered ]
]

{ #category : 'private' }
AbTopicManagerRipple >> publishTopicsUpdated [

	self publish: (Dictionary new
		 at: 'event' put: 'topicsUpdated';
		 at: 'requesterId' put: self webSocket token;
		 yourself) to: #topicsUpdated
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onTopicAdded: aTopic [

	self subscribeToTopic: aTopic.
	self pushToClient: (Dictionary new
		 at: 'event' put: 'topicAdded';
		 at: 'topic' put: (self topicJson: aTopic);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onTopicRemoved: aTopic [

	aTopic announcer unsubscribe: self.
	self pushToClient: (Dictionary new
		 at: 'event' put: 'topicRemoved';
		 at: 'topicId' put: aTopic topicId;
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onMessageAdded: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'messageAdded';
		 at: 'topicId' put: ann topic topicId;
		 at: 'message' put: (self messageJson: ann message);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onStatusChanged: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'statusChanged';
		 at: 'topicId' put: ann topic topicId;
		 at: 'status' put: ann status asString;
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onModelChanged: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'modelChanged';
		 at: 'topicId' put: ann topic topicId;
		 at: 'options' put: (self modelOptionsJson: ann topic);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onModeChanged: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'modeChanged';
		 at: 'topicId' put: ann topic topicId;
		 at: 'options' put: (self modeOptionsJson: ann topic);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onGoalChanged: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'goalChanged';
		 at: 'topicId' put: ann topic topicId;
		 at: 'goal' put: (ann goal ifNil: [ '' ]);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onCommandsChanged: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'commandsChanged';
		 at: 'topicId' put: ann topic topicId;
		 at: 'commands'
		 put: (ann commands
			  ifNil: [ #() ]
			  ifNotNil: [ :cmds | cmds collect: [ :cmd | cmd asDictionary ] ]);
		 yourself)
]

{ #category : 'topic events' }
AbTopicManagerRipple >> onCritReviewFinished: ann [

	self pushToClient: (Dictionary new
		 at: 'event' put: 'critReviewFinished';
		 at: 'topicId' put: ann topic topicId;
		 at: 'kind' put: ann kind asString;
		 at: 'unresolvedCount' put: ann unresolvedCount;
		 yourself)
]
