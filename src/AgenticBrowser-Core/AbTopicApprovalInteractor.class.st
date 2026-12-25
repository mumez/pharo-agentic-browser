"
I handle the human-in-the-loop approvals of a topic: AI permission requests and package export requests.

Responsibility:
- I add approval requests to the topic's messages and wait for the human to answer them.
- I resolve requests by the human's answer, by the configured timeout option, or as disconnected.
- I find the approval requests that are still pending.
- I drive the topic's state so that it waits for the human only while an AI permission request is pending.

Collaborators:
- AbTopic: I am owned by a topic; its messages, state machine, settings, announcer, and logger hold everything I work on.
- AbMessage: Each approval request is a message that keeps its options and its answer (approvalOption).
- AbConstants: I use its default approval options and the disconnected option.
- AbTopicHandler: It asks me for AI permissions on behalf of the agent.
- AbTopicRelatedPackagesWatcher: It asks me for package export approvals.

Public API and Key Messages:
- #requestPermission: / #requestPermission:options: - Block the calling process until an AI permission request is answered; answer the chosen option.
- #requestPackageExport: - Block the calling process until an export request is answered; answer the chosen option.
- #resolveApproval:withOptionId: - Resolve the approval shown in the UI.
- #resolveCurrentPendingApprovalWithOptionId: - Resolve the current pending approval (AI permission requests first).
- #pendingApprovalMessage / #pendingApprovalMessageWithId: - Find an unanswered approval request.
- #pendingApprovalMessages - All unanswered approval requests, oldest first.
- #abortPendingApprovals - Release all waiting requests when the topic disconnects.

Internal Representation:
- topic - The AbTopic I belong to. I keep no approval state of my own.

Implementation Points:
- Waits are blocking (poll loop on the calling process) and time out using the topic's settings; the UI process must not call the request methods.
- Export approvals never make the agent wait, so they leave the topic's state unchanged.
"
Class {
	#name : 'AbTopicApprovalInteractor',
	#superclass : 'Object',
	#instVars : [
		'topic'
	],
	#category : 'AgenticBrowser-Core',
	#package : 'AgenticBrowser-Core'
}

{ #category : 'instance creation' }
AbTopicApprovalInteractor class >> on: anAbTopic [

	^ self new
		  topic: anAbTopic;
		  yourself
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> abortPendingApprovals [
	"Abort every request before announcing any, so the UI does not show another one that is
	about to be aborted."

	| abortedMessages |
	abortedMessages := self pendingApprovalMessages.
	abortedMessages do: [ :msg | msg approvalOption: AbConstants disconnected ].
	abortedMessages do: [ :msg | self topic announceMessageAdded: msg ].
	(abortedMessages anySatisfy: [ :msg | msg blocksAgentProgress ])
		ifTrue: [ self resumeWorkingUnlessAiPermissionPending ]
]

{ #category : 'adding' }
AbTopicApprovalInteractor >> addAiPermissionRequest: aDescription [

	^ self
		addAiPermissionRequest: aDescription
		options: AbConstants defaultApprovalOptions
]

{ #category : 'adding' }
AbTopicApprovalInteractor >> addAiPermissionRequest: aDescription options: approvalOptions [

	| msg |
	msg := AbMessage
		       aiPermissionRequestText: aDescription
		       options: approvalOptions.
	self topic messages add: msg.
	self topic announceMessageAdded: msg.
	^ msg
]

{ #category : 'private' }
AbTopicApprovalInteractor >> addAiPermissionRequestAndWaitForHuman: aDescription options: approvalOptions [
	"The request may be answered or aborted right after it is announced, before the topic starts
	waiting for human; nobody would resume the topic then, so do it here."

	| msg |
	msg := self addAiPermissionRequest: aDescription options: approvalOptions.
	self topic stateMachine handleEvent: #permissionRequested.
	msg approvalOption ifNotNil: [ self resumeWorkingUnlessAiPermissionPending ].
	self logger debug: 'addAiPermissionRequest: status(after permissionRequested)='
		, self topic status printString.
	^ msg
]

{ #category : 'adding' }
AbTopicApprovalInteractor >> addExportApprovalRequest: aDescription [

	^ self
		addExportApprovalRequest: aDescription
		options: AbConstants defaultApprovalOptions
]

{ #category : 'adding' }
AbTopicApprovalInteractor >> addExportApprovalRequest: aDescription options: approvalOptions [

	| msg |
	msg := AbMessage
		       exportApprovalRequestText: aDescription
		       options: approvalOptions.
	self topic messages add: msg.
	self topic announceMessageAdded: msg.
	^ msg
]

{ #category : 'testing' }
AbTopicApprovalInteractor >> hasPendingApprovalRequest [

	^ self pendingApprovalMessages notEmpty
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> logger [

	^ self topic logger
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> pendingAiPermissionMessage [

	^ self pendingApprovalMessages
		detect: [ :m | m isAiPermission ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> pendingApprovalMessage [

	^ self pendingAiPermissionMessage ifNil: [ self pendingExportApprovalMessage ]
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> pendingApprovalMessageWithId: aMessageId [

	^ self pendingApprovalMessages
		detect: [ :m | m id = aMessageId ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> pendingApprovalMessages [

	^ self topic messages select: [ :m |
		  m isApprovalRequest and: [ m approvalOption isNil ] ]
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> pendingExportApprovalMessage [

	^ self pendingApprovalMessages
		detect: [ :m | m isExportApproval ]
		ifNone: [ nil ]
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> requestPackageExport: aDescription [

	| msg responseOnTime |
	self logger debug: 'requestPackageExport: waiting for human. description=' , aDescription printString.
	msg := self addExportApprovalRequest: aDescription options: AbConstants defaultApprovalOptions.
	responseOnTime := self waitForExportApprovalOf: msg.
	responseOnTime ifNil: [self respondExportOnTimeout: msg].
	self logger debug: 'requestPackageExport: done. response=' , msg approvalOption printString.
	^ msg approvalOption
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> requestPermission: aDescription [

	^ self requestPermission: aDescription options: AbConstants defaultApprovalOptions
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> requestPermission: aDescription options: approvalOptions [

	| msg responseOnTime |
	self logger debug: 'requestPermission: waiting for human. description=' , aDescription printString.
	msg := self addAiPermissionRequestAndWaitForHuman: aDescription options: approvalOptions.
	responseOnTime := self waitForAiPermissionOf: msg.
	responseOnTime ifNil: [self respondAiPermissionOnTimeout: msg].
	self logger debug: 'requestPermission: done. response=' , msg approvalOption printString.
	^ msg approvalOption
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> resolveApproval: anApprovalMessage withOptionId: anOptionId [
	"Answer anApprovalMessage, the request shown to the human; it may already have been
	answered by a timeout, which keeps its answer. The agent may ask for several permissions
	at once: announce the next pending request, and resume working once no request that
	blocks the agent is left (#pendingApprovalMessage answers those first)."

	anApprovalMessage ifNil: [ ^ self ].
	anApprovalMessage approvalOption ifNil: [
		anApprovalMessage approvalOption: anOptionId.
		self topic announceMessageAdded: anApprovalMessage ].
	self pendingApprovalMessage ifNotNil: [ :next |
		self topic announceMessageAdded: next.
		next blocksAgentProgress ifTrue: [ ^ self ] ].
	self resumeWorkingUnlessAiPermissionPending.
	self logger debug: 'resolveApproval: status(after humanResponded)=' , self topic status printString.
	self logger debug: 'resolveApproval: done'
]

{ #category : 'operations' }
AbTopicApprovalInteractor >> resolveCurrentPendingApprovalWithOptionId: anOptionId [
	"Answer the current pending request (see #pendingApprovalMessage: AI permission requests
	come before export approvals), for clients that do not know which request is shown."

	self resolveApproval: self pendingApprovalMessage withOptionId: anOptionId
]

{ #category : 'private' }
AbTopicApprovalInteractor >> respondAiPermissionOnTimeout: aMessage [
	"Resolve it the same way as a human answer, so other pending requests keep the topic waiting for human.
	A message the human answered just before the timeout was already resolved."

	self
		respondOnTimeoutBy: [
			self logger debug: 'requestPermission: timeout reached, auto resolving by timeout option'.
			self resolveApproval: aMessage withOptionId: self topic settings aiPermissionTimeoutOption ]
		doNothingIfAnswered: aMessage
]

{ #category : 'private' }
AbTopicApprovalInteractor >> respondExportOnTimeout: aMessage [
	"Export approvals never make the agent wait, so the state is left unchanged."

	self
		respondOnTimeoutBy: [
			self logger debug: 'requestPackageExport: timeout reached, auto resolving by timeout option'.
			aMessage approvalOption: self topic settings exportApprovalTimeoutOption.
			self topic announceMessageAdded: aMessage ]
		doNothingIfAnswered: aMessage
]

{ #category : 'private' }
AbTopicApprovalInteractor >> respondOnTimeoutBy: aBlock doNothingIfAnswered: aMessage [
	"A timeout resolves only a message nobody answered yet; the human may have answered just before it fired."

	aMessage approvalOption ifNotNil: [ ^ self ].
	aBlock value
]

{ #category : 'private' }
AbTopicApprovalInteractor >> resumeWorkingUnlessAiPermissionPending [

	self pendingAiPermissionMessage ifNotNil: [ ^ self ].
	self topic isWaitingForHuman ifTrue: [ self topic stateMachine handleEvent: #humanResponded ]
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> topic [

	^ topic
]

{ #category : 'accessing' }
AbTopicApprovalInteractor >> topic: anAbTopic [

	topic := anAbTopic
]

{ #category : 'private' }
AbTopicApprovalInteractor >> waitForAiPermissionOf: aMessage [

	^ self
		waitForApprovalOf: aMessage
		timeoutSeconds: self topic settings aiPermissionWaitTimeoutSeconds
]

{ #category : 'private' }
AbTopicApprovalInteractor >> waitForApprovalOf: aMessage timeoutSeconds: timeoutSeconds [

	| waitSeconds |
	waitSeconds := 0.
	[ aMessage approvalOption isNil and: [ waitSeconds < timeoutSeconds ] ] whileTrue: [
		1 second wait.
		waitSeconds := waitSeconds + 1 ].
	^ aMessage approvalOption
]

{ #category : 'private' }
AbTopicApprovalInteractor >> waitForExportApprovalOf: aMessage [

	^ self
		waitForApprovalOf: aMessage
		timeoutSeconds: self topic settings exportApprovalWaitTimeoutSeconds
]
