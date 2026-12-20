"
I render the left-sidebar topic list and dispatch all topic-level operations via a context menu.

Responsibility:
- I display all registered AbTopics as a sorted list with status icons and agent-name labels.
- I support two sort modes: alphabetical by title and descending by last-updated timestamp.
- I provide a context menu with operations: Rename, Delete, Inspect, Change Agent, Set Goal, Set Working Directory, Clear Session ID, Set Target Packages, Apply Updated External Packages, Edit Settings, and Review by crit when crit review is available.
- I subscribe to AbTopicManager and each topic's announcer so the list refreshes automatically on status changes and topic add/remove events.
- I fire a user-supplied block when a topic is selected, allowing AbBrowserPresenter to update AbChatPresenter.

Collaborators:
- AbTopicManager: I query it for the full topic list and subscribe to AbTopicAdded/AbTopicRemoved announcements.
- AbTopic: I subscribe to AbTopicStatusChanged on each topic to trigger list refresh.
- AbSettingsPresenter: I open it via #openOnTopic: for per-topic settings editing.
- AbNewTopicDialog / AbSetAgentDialog / AbPackagePrefixesDialog: I open these dialogs for the relevant context-menu actions.
- AbChatPresenter: Indirectly notified via the onTopicSelected callback set by AbBrowserPresenter.
- AbWebBrowserOpener: I open the crit review URL in the web browser when a review starts.

Public API and Key Messages:
- #onTopicSelected: - Register a one-argument block called when the user selects a topic.
- #refresh - Reload and re-sort the topic list from AbTopicManager.

Internal Representation:
- topicList - The SpListPresenter showing topics with icons.
- sortMode - Symbol (#title or #lastUpdated) controlling current sort order.
- onTopicSelectedBlock - Optional callback block; receives the selected AbTopic.
- topicManager - The AbTopicManager to use; defaults lazily to AbTopicManager default.
- webBrowserOpener - The object answering #open: for URLs; defaults lazily to AbWebBrowserOpener.
"
Class {
	#name : 'AbTopicListPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'topicList',
		'sortDropList',
		'newTopicButton',
		'onTopicSelectedBlock',
		'sortMode',
		'topicManager',
		'webBrowserOpener'
	],
	#category : 'AgenticBrowser-UI',
	#package : 'AgenticBrowser-UI'
}

{ #category : 'private' }
AbTopicListPresenter >> addReviewByCritGroupTo: aMenu for: aTopic [

	aTopic critDaemon isAvailable ifFalse: [ ^ self ].
	aMenu addGroup: [ :group |
		group addItem: [ :item |
			item
				name: 'Review by crit';
				enabled: aTopic critDaemon refusalReasonOnStart isNil;
				action: [ self onReviewByCritRequest ] ] ]
]

{ #category : 'private' }
AbTopicListPresenter >> applyUpdatedExternalPackagesFor: aTopic [

	| packageNames |
	packageNames := aTopic updatedExternalPackageNames asSortedCollection.
	packageNames ifEmpty: [
		aTopic addSystemMessage: 'No externally updated packages to apply.'.
		^ self ].
	packageNames do: [ :packageName | aTopic addPackagePrefix: packageName ].
	aTopic clearUpdatedExternalPackageNames.
	self onPackagePrefixSet: aTopic.
	aTopic addSystemMessage:
		'Added ' , packageNames size printString
		, ' external package(s) to tracked prefixes.'
]

{ #category : 'private' }
AbTopicListPresenter >> buildTopicContextMenu [

	| topic notWorking menu |
	topic := self topicList selectedItem.
	notWorking := topic isWorking not.
	menu := SpMenuPresenter new
		  addGroup: [ :group |
			  group
				  addItem: [ :item | item name: 'Rename...'; action: [ self onRenameTopicRequest ] ];
				  addItem: [ :item | item name: 'Delete'; enabled: notWorking; action: [ self onDeleteTopicRequest ] ];
				  addItem: [ :item | item name: 'Copy'; action: [ self onCopyTopicRequest ] ];
				  addItem: [ :item | item name: 'Inspect...'; action: [ self onInspectTopicRequest ] ] ];
		  addGroup: [ :group |
			  group
				  addItem: [ :item | item name: 'Change Agent...'; enabled: notWorking; action: [ self onSetAgentRequest ] ];
				  addItem: [ :item | item name: 'Set Goal...'; action: [ self onSetGoalRequest ] ];
				  addItem: [ :item | item name: 'Set Working Directory...'; enabled: notWorking; action: [ self onSetWorkingDirectoryRequest ] ];
				  addItem: [ :item | item name: 'Clear Session ID'; enabled: notWorking; action: [ self onClearSessionIdRequest ] ] ];
		  addGroup: [ :group |
			  group
				  addItem: [ :item | item name: 'Set Target Packages...'; enabled: notWorking; action: [ self onSetTargetPackagesRequest ] ];
				  addItem: [ :item | item name: 'Apply Updated External Packages'; enabled: notWorking; action: [ self onApplyUpdatedExternalPackagesRequest ] ] ];
		  addGroup: [ :group |
			  group addItem: [ :item | item name: 'Edit Settings...'; action: [ self onEditSettingsRequest ] ] ];
		  yourself.
	self addReviewByCritGroupTo: menu for: topic.
	^ menu
]

{ #category : 'initialization' }
AbTopicListPresenter >> connectPresenters [

	topicList whenSelectionChangedDo: [ :selection |
		selection selectedItem ifNotNil: [ :topic |
			onTopicSelectedBlock ifNotNil: [ onTopicSelectedBlock value: topic ] ] ].
	topicList contextMenu: [ topicList selectedItem ifNotNil: [ self buildTopicContextMenu ] ].
	sortDropList whenSelectedItemChangedDo: [ :selected |
		selected ifNotNil: [
			self sortMode: selected value.
			self refresh ] ].
	newTopicButton action: [ self onNewTopicRequest ].
	self subscribeToTopicManager.
	self refresh
]

{ #category : 'layout' }
AbTopicListPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpBoxLayout newLeftToRight
				   vAlignCenter;
				   add: (self newLabel label: 'Sort:') withConstraints: [ :c | c width: 40 ];
				   add: self sortDropList;
				   yourself)
		  withConstraints: [ :c | c height: 32 ];
		  add: self topicList;
		  add: self newTopicButton
		  withConstraints: [ :c | c height: 32 ];
		  yourself
]

{ #category : 'initialization' }
AbTopicListPresenter >> release [

	self unsubscribeFromTopicManager
]

{ #category : 'private' }
AbTopicListPresenter >> iconNameFor: aTopic [

	aTopic isInitial ifTrue: [ ^ #blueCircle ].
	aTopic isWorking ifTrue: [ ^ #sparkle ].
	aTopic isWaitingForHuman ifTrue: [ ^ #question ].
	aTopic isGoalAchieved ifTrue: [ ^ #check ].
	aTopic isEndTurn ifTrue: [ ^ #greenCircle ].
	^ #redCircle
]

{ #category : 'initialization' }
AbTopicListPresenter >> initializePresenters [

	super initializePresenters.
	topicList := self newList.
	topicList display: [ :topic | self topicListLabelFor: topic ].
	topicList displayIcon: [ :item |
		AbUiConstants iconNamed: (self iconNameFor: item) ].
	sortDropList := self newDropList.
	sortDropList items: self sortOptions.
	sortDropList display: [ :option | option key ].
	sortMode := #lastUpdated.
	sortDropList selectItem: self sortOptions second.
	newTopicButton := self newButton.
	newTopicButton label: '+ New Topic'
]

{ #category : 'accessing' }
AbTopicListPresenter >> newTopicButton [

	^ newTopicButton
]

{ #category : 'private' }
AbTopicListPresenter >> onEditSettingsRequest [

	| topic |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	AbSettingsPresenter openOnTopic: topic
]

{ #category : 'private' }
AbTopicListPresenter >> onReviewByCritRequest [

	| topic |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	[ topic critDaemon
		startReviewForHost: 'localhost'
		ifStarted: [ :url :port | self openCritReviewUrl: url ]
		ifFailed: [ :reason | ] ] forkAt: Processor userBackgroundPriority
]

{ #category : 'private' }
AbTopicListPresenter >> openCritReviewUrl: urlString [

	self webBrowserOpener open: urlString
]

{ #category : 'private' }
AbTopicListPresenter >> onApplyUpdatedExternalPackagesRequest [

	| topic |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	self applyUpdatedExternalPackagesFor: topic
]

{ #category : 'private' }
AbTopicListPresenter >> onClearSessionIdRequest [

	| topic |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	topic clearSessionId
]

{ #category : 'private' }
AbTopicListPresenter >> onCopyTopicRequest [

	| selectedTopic newTopic |
	selectedTopic := self topicList selectedItem.
	selectedTopic ifNil: [ ^ self ].
	newTopic := selectedTopic copyForNewSession.
	self topicManager addTopic: newTopic.
	self defer: [ self refresh. self topicList selectItem: newTopic ]
]

{ #category : 'private' }
AbTopicListPresenter >> onDeleteTopicRequest [

	| selectedTopic |
	selectedTopic := self topicList selectedItem.
	selectedTopic ifNil: [ ^ self ].
	(UIManager default
		 confirm: 'Delete topic "' , selectedTopic title , '"?'
		 label: 'Confirm Delete')
		ifTrue: [
			self topicManager removeTopic: selectedTopic.
			self defer: [ self refresh ] ]
]

{ #category : 'private' }
AbTopicListPresenter >> onInspectTopicRequest [

	| selectedTopic |
	selectedTopic := self topicList selectedItem.
	selectedTopic ifNil: [ ^ self ].
	selectedTopic inspect
]

{ #category : 'private' }
AbTopicListPresenter >> onNewTopicRequest [

	| dialog |
	dialog := AbNewTopicDialog new.
	dialog openModal.
	dialog topic ifNotNil: [ :topic |
		self topicManager addTopic: topic.
		self defer: [ self refresh. self topicList selectItem: topic ] ]
]

{ #category : 'private' }
AbTopicListPresenter >> onPackagePrefixSet: aTopic [

	| workDir matchingNames |
	workDir := aTopic workingDirectory.
	matchingNames := aTopic matchingPackageNames.
	matchingNames
		ifEmpty: [
			aTopic addSystemMessage:
				'No packages match ' , aTopic packagePrefixes asSortedCollection printString
				, '. Starting new project development.' ]
		ifNotEmpty: [
			aTopic addSystemMessage:
				'Tracking ' , matchingNames size printString , ' package(s). Working directory: '
				, workDir path fullName ]
]

{ #category : 'private' }
AbTopicListPresenter >> onRenameTopicRequest [

	| selectedTopic newTitle |
	selectedTopic := self topicList selectedItem.
	selectedTopic ifNil: [ ^ self ].
	newTitle := UIManager default
				    request: 'New title:'
				    initialAnswer: selectedTopic title
				    title: 'Rename Topic'.
	(newTitle isNil or: [ newTitle trimBoth isEmpty ]) ifTrue: [ ^ self ].
	selectedTopic title: newTitle trimBoth.
	self defer: [ self refresh ]
]

{ #category : 'private' }
AbTopicListPresenter >> onSetAgentRequest [

	| topic dialog |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	dialog := AbSetAgentDialog new.
	dialog selectCurrentArguments: topic agentArguments.
	dialog openModal.
	dialog selectedArguments ifNil: [ ^ self ].
	topic sessionId ifNotNil: [
		(UIManager default
			 confirm: 'The active agent session will be disconnected. Continue?'
			 label: 'Change Agent') ifFalse: [ ^ self ].
		topic clearSessionId ].
	topic agentArguments: dialog selectedArguments.
	self defer: [ self refresh ]
]

{ #category : 'private' }
AbTopicListPresenter >> onSetGoalRequest [

	| topic goalText |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	goalText := UIManager default
		request: 'Goal (completion condition):'
		initialAnswer: (topic topicGoal ifNotNil: [ :g | g description ] ifNil: [ '' ])
		title: 'Set Goal'.
	(goalText isNil or: [ goalText trimBoth isEmpty ]) ifTrue: [ ^ self ].
	topic goalDescription: goalText trimBoth
]

{ #category : 'private' }
AbTopicListPresenter >> onSetTargetPackagesRequest [

	| topic dialog |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	dialog := AbPackagePrefixesDialog new.
	dialog prefixPatterns: topic packagePrefixes asOrderedCollection.
	dialog openModal.
	topic packagePrefixes: dialog prefixPatterns.
	self onPackagePrefixSet: topic
]

{ #category : 'private' }
AbTopicListPresenter >> onSetWorkingDirectoryRequest [

	| topic directoryPath |
	topic := self topicList selectedItem.
	topic ifNil: [ ^ self ].
	directoryPath := UIManager default
		request: 'Working directory path:'
		initialAnswer: topic workingDirectoryPath
		title: 'Set Working Directory'.
	(directoryPath isNil or: [ directoryPath trimBoth isEmpty ])
		ifTrue: [ ^ self ].
	topic workingDirectoryPath: directoryPath trimBoth.
	self defer: [ self refresh ]
]

{ #category : 'accessing' }
AbTopicListPresenter >> onTopicSelected: aBlock [

	onTopicSelectedBlock := aBlock
]

{ #category : 'refreshing' }
AbTopicListPresenter >> refresh [

	| items |
	items := self topicManager topics asArray.
	self topicList items: (self sortedTopics: items)
]

{ #category : 'accessing' }
AbTopicListPresenter >> sortDropList [

	^ sortDropList
]

{ #category : 'accessing' }
AbTopicListPresenter >> sortMode [

	^ sortMode ifNil: [ #lastUpdated ]
]

{ #category : 'accessing' }
AbTopicListPresenter >> sortMode: aSymbol [

	sortMode := aSymbol
]

{ #category : 'accessing' }
AbTopicListPresenter >> topicManager [

	^ topicManager ifNil: [ topicManager := AbTopicManager default ]
]

{ #category : 'accessing' }
AbTopicListPresenter >> topicManager: anAbTopicManager [

	topicManager := anAbTopicManager
]

{ #category : 'private' }
AbTopicListPresenter >> sortOptions [

	^ {
		  'Title (A-Z)' -> #title.
		  'Last Updated (Newest)' -> #lastUpdated }
]

{ #category : 'private' }
AbTopicListPresenter >> sortedTopics: aCollection [

	self sortMode = #title ifTrue: [
		^ aCollection asSortedCollection: [ :a :b |
			  self compareByTitle: a with: b ] ].
	^ aCollection asSortedCollection: [ :a :b |
		  self compareByLastUpdated: a with: b ]
]

{ #category : 'private' }
AbTopicListPresenter >> compareByLastUpdated: aTopic with: anotherTopic [

	| time anotherTime |
	time := aTopic lastUpdated.
	anotherTime := anotherTopic lastUpdated.
	"Equality (not identity) also matches nil = nil, so topics never updated fall back to title order"
	time = anotherTime ifTrue: [ ^ self compareByTitle: aTopic with: anotherTopic ].
	time ifNil: [ ^ false ].
	anotherTime ifNil: [ ^ true ].
	^ time > anotherTime
]

{ #category : 'subscriptions' }
AbTopicListPresenter >> subscribeToTopicManager [

	AbTopicManager announcer weak
		when: AbTopicManagerLoaded
		do: [ :ann | self onTopicManagerLoaded: ann ]
		for: self.
	self subscribeToTopicManagerEvents
]

{ #category : 'subscriptions' }
AbTopicListPresenter >> subscribeToTopic: aTopic [

	aTopic announcer
		when: AbTopicStatusChanged
		do: [ self defer: [ self refresh ] ]
		for: self
]

{ #category : 'subscriptions' }
AbTopicListPresenter >> subscribeToTopicManagerEvents [

	self topicManager topicsDo: [ :t | self subscribeToTopic: t ].
	self topicManager announcer
		when: AbTopicAdded
		do: [ :ann |
			self subscribeToTopic: ann topic.
			self defer: [ self refresh ] ]
		for: self.
	self topicManager announcer
		when: AbTopicRemoved
		do: [ :ann |
			ann topic announcer unsubscribe: self.
			self defer: [ self refresh ] ]
		for: self
]

{ #category : 'private' }
AbTopicListPresenter >> compareByTitle: aTopic with: anotherTopic [

	(aTopic title asLowercase = anotherTopic title asLowercase)
		ifTrue: [ ^ aTopic topicId < anotherTopic topicId ].
	^ aTopic title asLowercase < anotherTopic title asLowercase
]

{ #category : 'accessing' }
AbTopicListPresenter >> topicList [

	^ topicList
]

{ #category : 'private' }
AbTopicListPresenter >> topicListLabelFor: aTopic [

	| label |
	label := aTopic title.
	aTopic agentArguments ifNotEmpty: [ :args |
		label := label , ' (' , args first , ')' ].
	^ label
]

{ #category : 'subscriptions' }
AbTopicListPresenter >> onTopicManagerLoaded: ann [

	self topicManager topicsDo: [ :t | t announcer unsubscribe: self ].
	self topicManager announcer unsubscribe: self.
	self topicManager: ann topicManager.
	self subscribeToTopicManagerEvents.
	self defer: [ self refresh ]
]

{ #category : 'subscriptions' }
AbTopicListPresenter >> unsubscribeFromTopicManager [

	AbTopicManager announcer unsubscribe: self.
	self topicManager topicsDo: [ :t |
		t announcer unsubscribe: self ].
	self topicManager announcer unsubscribe: self
]

{ #category : 'accessing' }
AbTopicListPresenter >> webBrowserOpener [

	^ webBrowserOpener ifNil: [ webBrowserOpener := AbWebBrowserOpener new ]
]

{ #category : 'accessing' }
AbTopicListPresenter >> webBrowserOpener: anOpener [

	webBrowserOpener := anOpener
]
