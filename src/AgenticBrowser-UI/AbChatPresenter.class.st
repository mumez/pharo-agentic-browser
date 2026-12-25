"
I am the chat pane for a single topic, occupying the right side of the Agentic Browser window.

Responsibility:
- I display the message history through AbMessagesPresenter and route input through AbNormalInputPresenter or AbConfirmPresenter depending on whether approval is pending.
- I place AbChatStatusBarPresenter below the input area and wire its buttons and drop-list selections to my topic and input.
- I subscribe to topic announcements (AbMessageAdded, AbTopicStatusChanged, AbTopicCurrentModelChanged, AbTopicCurrentModeChanged, AbTopicAvailableCommandsChanged) and update the UI accordingly.
- I switch layouts dynamically between ""normal"" and ""approval"" mode when an AbMessage with isApprovalRequest = true arrives.
- I prepend the topic's #initialPromptSkill setting (e.g. '/st-buddy') and a space to the first human message sent in a topic, unless the setting is empty.
- I collect @mention resources (code and screenshots) and selected file attachments from the input text before sending a prompt.

Collaborators:
- AbTopic: I subscribe to its announcer and forward user actions (sendPrompt:withResources:, cancelPrompt, setConfigOptionId:value:).
- AbTopicApprovalInteractor: I forward the user's approval answers (resolveApproval:withOptionId:) to the topic's interactor.
- AbMessagesPresenter: I delegate message rendering to it.
- AbNormalInputPresenter: My default input widget; I enable/disable Cancel based on topic status.
- AbChatStatusBarPresenter: My status bar; I start/stop its dots animation from the topic status.
- AbConfigOptionsBarPresenter: The drop-list row in my status bar (#configOptionsBar); I sync it with my topic and forward its selections to the topic.
- AbConfirmPresenter: Replaces the input area during approval mode.
- AbScreenshotAttachment: I call #captureAndSave on click and insert the mention string.
- AbFileAttachment: I create file attachments from user-selected files and add them only when their [filename] mention still exists.
- AbCodeMentionParser / AbCodeMentionEmbedder / AbScreenshotParser: I parse @mentions from text before sending.

Public API and Key Messages:
- #topic: - Bind to a new AbTopic; unsubscribes from the old one and re-renders.
- #enterApprovalMode: / #exitApprovalMode - Switch between input layouts.

Internal Representation:
- currentTopic - The currently displayed AbTopic; nil when no selection.
- pendingApprovalMessage - The AbMessage awaiting resolution; nil in normal mode.
- pendingFileAttachments - AbFileAttachments chosen for the next prompt, keyed by mention string.
"
Class {
	#name : 'AbChatPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'messagesPresenter',
		'normalInputPresenter',
		'confirmPresenter',
		'currentTopic',
		'pendingApprovalMessage',
		'logger',
		'statusBarPresenter',
		'fileChooserBlock',
		'pendingFileAttachments'
	],
	#category : 'AgenticBrowser-UI',
	#package : 'AgenticBrowser-UI'
}

{ #category : 'layout' }
AbChatPresenter >> confirmModeLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpPanedLayout newTopToBottom
				   positionOfSlider: 0.82;
				   add: self messagesPresenter;
				   add: self confirmPresenter;
				   yourself);
		  add: self statusBarPresenter withConstraints: [ :c | c height: 28 ];
		  yourself
]

{ #category : 'accessing' }
AbChatPresenter >> confirmPresenter [

	^ confirmPresenter
]

{ #category : 'initialization' }
AbChatPresenter >> connectPresenters [

	normalInputPresenter onSendAction: [ self onSendButtonClicked ].
	normalInputPresenter onCancelAction: [ self onCancelButtonClicked ].
	confirmPresenter onConfirmAction: [ self onConfirmButtonClicked ].
	confirmPresenter onDenyAction: [ self onDenyButtonClicked ].
	normalInputPresenter cancelEnabled: false.
	statusBarPresenter onScreenshotAction: [ self onScreenshotButtonClicked ].
	statusBarPresenter onFileAttachmentAction: [ self onFileAttachmentButtonClicked ].
	self configOptionsBar onCommandSelectedDo: [ :cmd |
		normalInputPresenter inputField text: (self inputTextForCommand: cmd) ].
	self configOptionsBar onConfigOptionSelectedDo: [ :configId :value |
		self onConfigOptionSelectedId: configId value: value ]
]

{ #category : 'accessing' }
AbChatPresenter >> configOptionsBar [

	^ self statusBarPresenter configOptionsBar
]

{ #category : 'accessing' }
AbChatPresenter >> currentAnswerAreaPresenter [
	"Returns the currently active answer area presenter: confirmPresenter in approval mode,
	 normalInputPresenter otherwise."

	^ pendingApprovalMessage
		  ifNil: [ normalInputPresenter ]
		  ifNotNil: [ confirmPresenter ]
]

{ #category : 'accessing' }
AbChatPresenter >> currentTopic [

	^ currentTopic
]

{ #category : 'accessing' }
AbChatPresenter >> currentTopic: aTopic [

	currentTopic := aTopic
]

{ #category : 'layout' }
AbChatPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: (SpPanedLayout newTopToBottom
				   positionOfSlider: 0.82;
				   add: self messagesPresenter;
				   add: self normalInputPresenter;
				   yourself);
		  add: self statusBarPresenter withConstraints: [ :c | c height: 28 ];
		  yourself
]

{ #category : 'initialization' }
AbChatPresenter >> release [

	self statusBarPresenter release.
	self unsubscribeFromTopic: self currentTopic.
	currentTopic := nil
]

{ #category : 'private' }
AbChatPresenter >> enterApprovalMode: anAbMessage [

	self pendingApprovalMessage: anAbMessage.
	self confirmPresenter confirmationText: anAbMessage text.
	self confirmPresenter approvalOptions: anAbMessage approvalOptions.
	self layout: self confirmModeLayout
]

{ #category : 'private' }
AbChatPresenter >> exitApprovalMode [

	self pendingApprovalMessage: nil.
	self layout: self defaultLayout.
	self messagesPresenter scrollToBottom.
	self configOptionsBar syncModelDropListFromTopic: self currentTopic.
	self configOptionsBar syncModeDropListFromTopic: self currentTopic
]

{ #category : 'initialization' }
AbChatPresenter >> initializePresenters [

	super initializePresenters.
	messagesPresenter := self instantiate: AbMessagesPresenter.
	normalInputPresenter := self instantiate: AbNormalInputPresenter.
	confirmPresenter := self instantiate: AbConfirmPresenter.
	statusBarPresenter := self instantiate: AbChatStatusBarPresenter
]

{ #category : 'private' }
AbChatPresenter >> inputTextForCommand: aString [
	| insertString |
	insertString := '/{1} '.
	^ insertString format: {aString}
]

{ #category : 'private' }
AbChatPresenter >> isFirstMessageInTopic [

	^ self currentTopic messages noneSatisfy: [ :m | m sender = #human ]
]

{ #category : 'accessing' }
AbChatPresenter >> logger [

	^ logger ifNil: [ logger := AbLocalLogger new ]
]

{ #category : 'accessing' }
AbChatPresenter >> messagesPresenter [

	^ messagesPresenter
]

{ #category : 'accessing' }
AbChatPresenter >> fileChooserBlock [

	^ fileChooserBlock
]

{ #category : 'accessing' }
AbChatPresenter >> fileChooserBlock: aBlock [

	fileChooserBlock := aBlock
]

{ #category : 'accessing' }
AbChatPresenter >> normalInputPresenter [

	^ normalInputPresenter
]

{ #category : 'event handling' }
AbChatPresenter >> onAvailableCommandsChanged: aTopic commands: aCollection [

	self configOptionsBar commandNames:
		((aCollection ifNil: [ #() ]) collect: [ :cmd | cmd name ])
]

{ #category : 'event handling' }
AbChatPresenter >> onConfigOptionSelectedId: aConfigId value: aValue [

	self currentTopic ifNil: [ ^ self ].
	self currentTopic setConfigOptionId: aConfigId value: aValue
]

{ #category : 'event handling' }
AbChatPresenter >> onCancelButtonClicked [

	self currentTopic ifNil: [ ^ self ].
	self currentTopic cancelPrompt
]

{ #category : 'event handling' }
AbChatPresenter >> onConfirmButtonClicked [

	self currentTopic ifNil: [ ^ self ].
	self currentTopic approvalInteractor
		resolveApproval: self pendingApprovalMessage
		withOptionId: self confirmPresenter selectedOptionId.
	self exitApprovalMode
]

{ #category : 'event handling' }
AbChatPresenter >> onDenyButtonClicked [

	self currentTopic ifNil: [ ^ self ].
	self currentTopic approvalInteractor
		resolveApproval: self pendingApprovalMessage
		withOptionId: self confirmPresenter selectedOptionIdForDenyAction.
	self exitApprovalMode
]

{ #category : 'event handling' }
AbChatPresenter >> onMessageAdded: anAbMessage [
	"Show one request at a time: keep the request on screen until the human answers it
	(onConfirmButtonClicked / onDenyButtonClicked); AbTopic then announces the next one."

	self messagesPresenter addOrUpdateMessage: anAbMessage.
	(anAbMessage == self pendingApprovalMessage and: [
		 anAbMessage approvalOption notNil ]) ifTrue: [ self exitApprovalMode ].
	(anAbMessage isApprovalRequest and: [
		 anAbMessage approvalOption isNil and: [ self pendingApprovalMessage isNil ] ])
		ifTrue: [ self enterApprovalMode: anAbMessage ]
]

{ #category : 'event handling' }
AbChatPresenter >> onScreenshotButtonClicked [

	| attachment |
	attachment := AbScreenshotAttachment captureAndSave.
	attachment ifNil: [ ^ self ].
	self normalInputPresenter insertMention: attachment mentionString
]

{ #category : 'event handling' }
AbChatPresenter >> onFileAttachmentButtonClicked [

	| topic selectedFile attachment |
	topic := self currentTopic ifNil: [ ^ self ].
	topic workingDirectory ensureExists.
	selectedFile := self selectFileForAttachmentIn: topic workingDirectory path.
	selectedFile ifNil: [ ^ self ].
	attachment := AbFileAttachment fromFileReference: selectedFile.
	self pendingFileAttachments at: attachment mentionString put: attachment.
	self normalInputPresenter insertMention: attachment mentionString
]

{ #category : 'event handling' }
AbChatPresenter >> onSendButtonClicked [

	| text initialPromptSkill promptText resources |
	self currentTopic ifNil: [ ^ self ].
	text := self normalInputPresenter inputText trimBoth.
	text ifEmpty: [ ^ self ].
	self normalInputPresenter clearInput.
	initialPromptSkill := self currentTopic settings initialPromptSkill.
	promptText := (self isFirstMessageInTopic and: [ initialPromptSkill notEmpty ])
		              ifTrue: [ '{1} {2}' format: { initialPromptSkill. text } ]
		              ifFalse: [ text ].
	resources := self collectResourcesForPrompt: text.
	self pendingFileAttachments removeAll.
	self currentTopic sendPrompt: promptText withResources: resources
]

{ #category : 'private' }
AbChatPresenter >> collectResourcesForPrompt: aString [

	| resources |
	resources := AbCodeMentionEmbedder resourcesFor: (AbCodeMentionParser parseFrom: aString).
	(AbScreenshotParser parseFrom: aString) , (self fileAttachmentsIncludedInText: aString) do: [ :att |
		att fileReference exists ifTrue: [ resources add: att ] ].
	^ resources
]

{ #category : 'private' }
AbChatPresenter >> fileAttachmentsIncludedInText: aString [

	^ (self pendingFileAttachments associations
		   select: [ :assoc | aString includesSubstring: assoc key ])
		  collect: [ :assoc | assoc value ]
]

{ #category : 'private' }
AbChatPresenter >> pendingFileAttachments [

	^ pendingFileAttachments ifNil: [ pendingFileAttachments := Dictionary new ]
]

{ #category : 'private' }
AbChatPresenter >> selectFileForAttachmentIn: aDirectory [

	self fileChooserBlock ifNotNil: [ :block | ^ block value: aDirectory ].
	^ self selectFileFromUiIn: aDirectory
]

{ #category : 'private' }
AbChatPresenter >> selectFileFromUiIn: aDirectory [

	^ UIManager default
		  chooseExistingFileReference: 'Select attachment file'
		  extensions: nil
		  path: aDirectory
]

{ #category : 'event handling' }
AbChatPresenter >> onTopicCurrentModelChanged: aTopic [

	self configOptionsBar syncModelDropListFromTopic: aTopic
]

{ #category : 'event handling' }
AbChatPresenter >> onTopicCurrentModeChanged: aTopic mode: aModeString [

	self configOptionsBar syncModeDropListFromTopic: aTopic
]

{ #category : 'event handling' }
AbChatPresenter >> onTopicStatusChanged: aTopic status: aStatus [

	aTopic == self currentTopic ifFalse: [ ^ self ].
	self logger debug: 'onTopicStatusChanged: topic='
		, aTopic title printString
		, ' status='
		, aStatus printString.
	self normalInputPresenter cancelEnabled: aStatus = #working.
	self configOptionsBar updateDropListsEnabled: aStatus = #endTurn.
	aStatus = #working
		ifTrue: [ self statusBarPresenter startDotsAnimation ]
		ifFalse: [ self statusBarPresenter stopDotsAnimation ].
	"Requests that do not block the agent stay on screen while it works."
	(self pendingApprovalMessage notNil and: [
		 self pendingApprovalMessage blocksAgentProgress and: [ aStatus ~= #waitingForHuman ] ])
		ifTrue: [ self exitApprovalMode ].
	self messagesPresenter refreshMessages
]

{ #category : 'accessing' }
AbChatPresenter >> pendingApprovalMessage [

	^ pendingApprovalMessage
]

{ #category : 'accessing' }
AbChatPresenter >> pendingApprovalMessage: aMessage [

	pendingApprovalMessage := aMessage
]

{ #category : 'private' }
AbChatPresenter >> rerenderMessages [

	self currentTopic ifNil: [ ^ self ].
	self messagesPresenter setMessages: self currentTopic messages
]

{ #category : 'accessing' }
AbChatPresenter >> statusBarPresenter [

	^ statusBarPresenter
]

{ #category : 'subscriptions' }
AbChatPresenter >> subscribeToTopic: aTopic [

	aTopic announcer
		when: AbMessageAdded
		do: [ :ann | self defer: [ self onMessageAdded: ann message ] ]
		for: self.
	aTopic announcer
		when: AbTopicStatusChanged
		do: [ :ann | self defer: [ self onTopicStatusChanged: ann topic status: ann status ] ]
		for: self.
	aTopic announcer
		when: AbTopicAvailableCommandsChanged
		do: [ :ann | self defer: [ self onAvailableCommandsChanged: ann topic commands: ann commands ] ]
		for: self.
	aTopic announcer
		when: AbTopicCurrentModelChanged
		do: [ :ann | self defer: [ self onTopicCurrentModelChanged: ann topic ] ]
		for: self.
	aTopic announcer
		when: AbTopicCurrentModeChanged
		do: [ :ann | self defer: [ self onTopicCurrentModeChanged: ann topic mode: ann mode ] ]
		for: self
]

{ #category : 'accessing' }
AbChatPresenter >> topic: anAbTopic [

	self unsubscribeFromTopic: self currentTopic.
	self currentTopic: anAbTopic.
	self pendingFileAttachments removeAll.
	anAbTopic ifNil: [
		self configOptionsBar commandNames: #().
		self onTopicCurrentModelChanged: nil.
		self onTopicCurrentModeChanged: nil mode: nil.
		normalInputPresenter cancelEnabled: false.
		self configOptionsBar updateDropListsEnabled: false.
		self statusBarPresenter stopDotsAnimation.
		^ self ].
	self subscribeToTopic: anAbTopic.
	self rerenderMessages.
	self onAvailableCommandsChanged: anAbTopic commands: anAbTopic availableCommands.
	self onTopicCurrentModelChanged: anAbTopic.
	self onTopicCurrentModeChanged: anAbTopic mode: anAbTopic currentMode.
	self onTopicStatusChanged: anAbTopic status: anAbTopic status
]

{ #category : 'subscriptions' }
AbChatPresenter >> unsubscribeFromTopic: aTopic [

	aTopic ifNil: [ ^ self ].
	aTopic announcer unsubscribe: self
]
