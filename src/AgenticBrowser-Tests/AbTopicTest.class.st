Class {
	#name : 'AbTopicTest',
	#superclass : 'AbTestCase',
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbTopicTest >> setUp [

	super setUp.

	AbSettings initialize
]

{ #category : 'tests' }
AbTopicTest >> testAddAiPermissionRequestAddsMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic addAiPermissionRequest: 'May I delete files?'.
	self assert: topic messages size equals: 1.
	self assert: msg isAiPermission.
	self assert: msg isApprovalRequest
]

{ #category : 'tests' }
AbTopicTest >> testAddAiTextChunkAppendsToExistingAiMessage [

	| topic |
	topic := AbTopic new.
	topic addAiTextChunk: 'Hello'.
	topic addAiTextChunk: ' world'.
	self assert: topic messages size equals: 1.
	self assert: topic messages last text equals: 'Hello world'
]

{ #category : 'tests' }
AbTopicTest >> testAddAiTextChunkCreatesMessage [

	| topic |
	topic := AbTopic new.
	topic addAiTextChunk: 'Hello'.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #ai.
	self assert: topic messages last text equals: 'Hello'
]

{ #category : 'tests' }
AbTopicTest >> testAddAiTextChunkDoesNotAppendToThinkMessage [

	| topic |
	topic := AbTopic new.
	topic addAiThoughtChunk: 'Thinking...'.
	topic addAiTextChunk: 'Response text'.
	self assert: topic messages size equals: 2.
	self assert: topic messages first text equals: 'Thinking...'.
	self assert: topic messages first isThink.
	self assert: topic messages second text equals: 'Response text'.
	self deny: topic messages second isThink
]

{ #category : 'tests' }
AbTopicTest >> testAddAiThoughtChunkCreatesThinkMessage [

	| topic |
	topic := AbTopic new.
	topic addAiThoughtChunk: 'Let me think...'.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #ai.
	self assert: topic messages last text equals: 'Let me think...'.
	self assert: topic messages last isThink
]

{ #category : 'tests' }
AbTopicTest >> testAddExportApprovalRequestAddsMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic addExportApprovalRequest: 'Export package Foo?'.
	self assert: topic messages size equals: 1.
	self assert: msg isExportApproval.
	self assert: msg isApprovalRequest
]

{ #category : 'tests' }
AbTopicTest >> testAvailableCommandsInitiallyEmpty [

	self assert: AbTopic new availableCommands isEmpty
]

{ #category : 'tests' }
AbTopicTest >> testCancelPromptCallsAcpCancelWithoutSystemMessage [

	| topic session mockClient |
	topic := AbTopic new.
	session := topic session.
	mockClient := MockObject new.
	mockClient
		on: #cancelBy:
		with: MockObject any
		verify: [ :aBlock |
			| params |
			params := ACPCancelParams buildBy: aBlock.
			self assert: params sessionId equals: 'session-1' ].
	session client: mockClient.
	session sessionId: 'session-1'.
	topic stateMachine handleEvent: #promptSent.

	topic cancelPrompt.

	self verify: mockClient.
	self assert: topic messages isEmpty.
	self assert: topic status equals: #endTurn
]

{ #category : 'tests' }
AbTopicTest >> testClearSessionIdDisconnectsAndClearsSessionId [

	| topic session mockClient |
	topic := AbTopic new.
	session := topic session.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ ].
	session client: mockClient.
	session sessionId: 'session-1'.

	topic clearSessionId.

	self verify: mockClient.
	self assert: topic sessionId isNil.
	self assert: topic client isNil
]

{ #category : 'tests' }
AbTopicTest >> testCurrentModelInitiallyNil [

	self assert: AbTopic new currentModel isNil
]

{ #category : 'tests' }
AbTopicTest >> testDisconnectAbortsPendingAiPermission [

	| topic done option |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic requestPermission: 'Approve this action?'.
	done signal ] fork.
	[ topic hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic disconnect.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: #disconnected
]

{ #category : 'tests' }
AbTopicTest >> testDisconnectAbortsPendingExportApproval [

	| topic done option |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic requestPackageExport: 'Export package Foo?'.
	done signal ] fork.
	[ topic hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic disconnect.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: #disconnected
]

{ #category : 'tests' }
AbTopicTest >> testDisconnectKeepsSessionIdAndAvailableCommandsAndClearsTransientSessionData [

	| topic session mockClient options modelOption commands |
	topic := AbTopic new.
	session := topic session.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ ].
	session client: mockClient.
	session sessionId: 'session-1'.
	commands := OrderedCollection
		with: (ACPAvailableCommand new rawValues: (Dictionary new
					  at: 'name' put: '/help';
					  at: 'description' put: 'Show help';
					  yourself)).
	topic updateAvailableCommands: commands.
	modelOption := ACPConfigOption new beModelCategory.
	modelOption rawValues at: 'currentValue' put: 'claude-opus-4'.
	options := OrderedCollection with: modelOption.
	topic updateConfigOptions: options.

	topic disconnect.

	self verify: mockClient.
	self assert: topic sessionId equals: 'session-1'.
	self assert: topic availableCommands size equals: 1.
	self assert: topic currentModel isNil
]

{ #category : 'tests' }
AbTopicTest >> testDisconnectWhileWaitingForHumanResumesWorking [

	| topic pending |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	self assert: topic status equals: #waitingForHuman.

	topic disconnect.
	self assert: pending approvalOption equals: AbConstants disconnected.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testDoneToWorkingOnNewPrompt [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	topic stateMachine handleEvent: #promptSent.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testEndedTransition [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	self assert: topic status equals: #endTurn
]

{ #category : 'tests' }
AbTopicTest >> testHasPendingApprovalRequest [

	| topic |
	topic := AbTopic new.
	self deny: topic hasPendingApprovalRequest.
	topic addAiPermissionRequest: 'Approve?'.
	self assert: topic hasPendingApprovalRequest
]

{ #category : 'tests' }
AbTopicTest >> testHasPendingApprovalRequestWithExportApproval [
	| topic |
	topic := AbTopic new.
	self deny: topic hasPendingApprovalRequest.
	topic addExportApprovalRequest: 'Export Foo?'.
	self assert: topic hasPendingApprovalRequest
]

{ #category : 'tests' }
AbTopicTest >> testHumanRespondedTransition [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	topic stateMachine handleEvent: #humanResponded.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testImportGuardNestingCounter [

	| topic workDir |
	topic := AbTopic new.
	workDir := topic workingDirectory.
	self deny: workDir isImportingFromSource.
	workDir beginImportFromSource.
	self assert: workDir isImportingFromSource.
	workDir beginImportFromSource.
	workDir endImportFromSource.
	self assert: workDir isImportingFromSource.
	workDir endImportFromSource.
	self deny: workDir isImportingFromSource
]

{ #category : 'tests' }
AbTopicTest >> testInitialStatus [

	self assert: AbTopic new status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testInitializeCreatesSessionWithBackReference [

	| topic |
	topic := AbTopic new.
	self assert: topic session topic equals: topic
]

{ #category : 'tests' }
AbTopicTest >> testLastUpdatedIsNilWhenNoMessages [

	self assert: AbTopic new lastUpdated isNil
]

{ #category : 'tests' }
AbTopicTest >> testLastUpdatedUsesNewestMessageUpdateTime [

	| topic firstMessage secondMessage |
	topic := AbTopic new.
	firstMessage := AbMessage sender: #ai text: 'First'.
	topic messages add: firstMessage.
	(Delay forMilliseconds: 1) wait.
	secondMessage := AbMessage sender: #ai text: 'Second'.
	topic messages add: secondMessage.
	(Delay forMilliseconds: 1) wait.
	firstMessage appendText: ' updated'.

	self assert: topic lastUpdated equals: firstMessage lastUpdated.
	self assert: topic lastUpdated > secondMessage lastUpdated
]

{ #category : 'tests' }
AbTopicTest >> testPendingAiPermissionMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic addAiPermissionRequest: 'Approve AI action?'.
	self assert: topic pendingAiPermissionMessage equals: msg
]

{ #category : 'tests' }
AbTopicTest >> testPendingApprovalMessagePrefersAiPermission [

	| topic exportMsg permMsg |
	topic := AbTopic new.
	exportMsg := topic addExportApprovalRequest: 'Export Foo?'.
	permMsg := topic addAiPermissionRequest: 'Allow AI action?'.
	self assert: topic pendingApprovalMessage equals: permMsg
]

{ #category : 'tests' }
AbTopicTest >> testPendingExportApprovalMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic addExportApprovalRequest: 'Export package Foo?'.
	self assert: topic pendingExportApprovalMessage equals: msg
]

{ #category : 'tests' }
AbTopicTest >> testPermissionRequestedTransition [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicTest >> testPermissionRequestedTransitionFromDone [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	topic stateMachine handleEvent: #permissionRequested.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicTest >> testPermissionRequestedTransitionFromIdle [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #permissionRequested.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicTest >> testPromptSentTransition [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testRequestPackageExportFromIdleReturnsResponse [

	| topic option done |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	[ topic hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testRequestPackageExportTimesOutAndRejects [

	| topic option done timedOut |
	topic := AbTopic new.
	AbSettings default exportApprovalWaitTimeoutSeconds: 0.
	done := Semaphore new.
	[
	option := topic requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants rejectOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testRequestPackageExportTimeoutAnnouncesMessageUpdate [
	"AbChatPresenter relies on AbMessageAdded to know an approval was resolved and close its
	confirm dialog; export-approval timeouts don't drive the state machine (unlike AI-permission
	timeouts), so they must announce explicitly or the UI is left showing a stale prompt."

	| topic option done timedOut announcedApprovalOptions |
	topic := AbTopic new.
	topic settings exportApprovalWaitTimeoutSeconds: 0.
	announcedApprovalOptions := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announcedApprovalOptions add: ann message approvalOption ]
		for: self.
	done := Semaphore new.
	[
	option := topic requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	[ timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: (announcedApprovalOptions includes: option) ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testRequestPackageExportTimesOutUsingExportApprovalTimeoutOption [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings exportApprovalWaitTimeoutSeconds: 0.
	topic settings exportApprovalTimeoutOption: AbConstants allowAlways.
	done := Semaphore new.
	[
	option := topic requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants allowAlways.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testRequestPermissionFromDoneTransitionsToWorking [

	| topic option done |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	done := Semaphore new.
	[
	option := topic requestPermission: 'Approve this action?'.
	done signal ] fork.
	[ topic hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testRequestPermissionReturnsResolvedResponse [

	| topic option done |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic requestPermission: 'Approve this action?'.
	done signal ] fork.
	[ topic hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce
]

{ #category : 'tests' }
AbTopicTest >> testRequestPermissionTimesOutUsingTopicSettings [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings aiPermissionWaitTimeoutSeconds: 0.
	done := Semaphore new.
	[
	option := topic requestPermission: 'Approve this action?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testRequestPermissionTimesOutUsingAiPermissionTimeoutOption [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings aiPermissionWaitTimeoutSeconds: 0.
	topic settings aiPermissionTimeoutOption: AbConstants allowAlways.
	done := Semaphore new.
	[
	option := topic requestPermission: 'Approve this action?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants allowAlways.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testAiPermissionTimeoutWithSeveralPendingKeepsWaitingForHuman [

	| topic timedOut pending |
	topic := AbTopic new.
	topic settings aiPermissionTimeoutOption: AbConstants allowAlways.
	topic stateMachine handleEvent: #promptSent.
	timedOut := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.

	topic respondAiPermissionOnTimeout: timedOut.
	self assert: timedOut approvalOption equals: AbConstants allowAlways.
	self assert: topic status equals: #waitingForHuman.
	self assert: topic pendingApprovalMessage equals: pending
]

{ #category : 'tests' }
AbTopicTest >> testAiPermissionTimeoutWithSeveralPendingAnnouncesTheNextPending [

	| topic timedOut pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	timedOut := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic respondAiPermissionOnTimeout: timedOut.
	self assert: announced last equals: pending ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testAiPermissionTimeoutOfLastPendingResumesWorking [

	| topic answered timedOut |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	timedOut := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants allowOnce.

	topic respondAiPermissionOnTimeout: timedOut.
	self assert: timedOut approvalOption equals: topic settings aiPermissionTimeoutOption.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testAiPermissionTimeoutOfAlreadyAnsweredMessageKeepsItsAnswer [
	"The human may answer just before the timeout fires."

	| topic answered |
	topic := AbTopic new.
	topic settings aiPermissionTimeoutOption: AbConstants rejectOnce.
	topic stateMachine handleEvent: #promptSent.
	answered := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	topic resolveApproval: answered withOptionId: AbConstants allowOnce.

	topic respondAiPermissionOnTimeout: answered.
	self assert: answered approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testAiPermissionTimeoutOfAlreadyAnsweredMessageWithSeveralPendingDoesNotAnnounceTheNextAgain [
	"The human answers the first request (which announces the second), then the first request's timeout fires."

	| topic answered pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: (announced occurrencesOf: pending) equals: 1.

	topic respondAiPermissionOnTimeout: answered.
	self assert: (announced occurrencesOf: pending) equals: 1.
	self assert: answered approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #waitingForHuman ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testExportApprovalTimeoutWhileWaitingForHumanKeepsWaitingForHuman [
	"Export approvals never make the agent wait, so their timeout must not resume working."

	| topic exportApproval aiPermission |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.

	topic respondExportOnTimeout: exportApproval.
	self assert: exportApproval approvalOption equals: topic settings exportApprovalTimeoutOption.
	self assert: aiPermission approvalOption isNil.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalAllowAlways [

	| topic msg |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	msg := AbMessage aiPermissionRequestText: 'May I modify DBAdapter?'.
	topic messages add: msg.
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: msg approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalRejectOnce [

	| topic msg |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	msg := AbMessage aiPermissionRequestText: 'May I delete files?'.
	topic messages add: msg.
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: msg approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testPendingApprovalMessageWithId [

	| topic answered pending |
	topic := AbTopic new.
	answered := topic addAiPermissionRequest: 'Read a?'.
	answered approvalOption: AbConstants allowOnce.
	pending := topic addExportApprovalRequest: 'Export Foo?'.
	self assert: (topic pendingApprovalMessageWithId: pending id) equals: pending.
	self assert: (topic pendingApprovalMessageWithId: answered id) isNil.
	self assert: (topic pendingApprovalMessageWithId: 'no-such-id') isNil
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalOfAlreadyAnsweredMessageAnnouncesTheNextPending [
	"The human clicks on a request a timeout has just answered: the click must still
	bring the next pending request to the screen."

	| topic answered pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants rejectOnce.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: announced last equals: pending ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalOfAlreadyAnsweredMessageKeepsItsAnswer [
	"The request on screen may have been answered by a timeout before the human clicks."

	| topic answered pending |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants rejectOnce.

	topic resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: answered approvalOption equals: AbConstants rejectOnce.
	self assert: pending approvalOption isNil
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalWithOptionIdAnswersTheGivenMessage [
	"An export approval may be on screen while an older AI permission request is pending:
	the answer must go to the request the human is looking at."

	| topic exportApproval aiPermission |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.

	topic resolveApproval: exportApproval withOptionId: AbConstants rejectOnce.
	self assert: exportApproval approvalOption equals: AbConstants rejectOnce.
	self assert: aiPermission approvalOption isNil.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalOfLastAiPermissionResumesWorkingWithExportApprovalPending [
	"Only AI permission requests make the agent wait: once none is left, the topic must
	resume working even if an export approval is still pending, so #turnEnded is not lost."

	| topic aiPermission exportApproval announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic resolveApproval: aiPermission withOptionId: AbConstants allowOnce.
	self assert: topic status equals: #working.
	self assert: exportApproval approvalOption isNil.
	self assert: announced last equals: exportApproval ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalWhenNotWaitingForHumanDoesNotChangeState [

	| topic msg |
	topic := AbTopic new.
	msg := AbMessage aiPermissionRequestText: 'Export?'.
	topic messages add: msg.
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testResolveCurrentPendingApprovalWithOptionId [

	| topic msg |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	msg := AbMessage
		       aiPermissionRequestText: 'Choose an option'
		       options: {
				       'Allow once' -> AbConstants allowOnce.
				       'Deny' -> AbConstants rejectOnce }.
	topic messages add: msg.
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: msg approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testResolveCurrentPendingApprovalWithOptionIdResolvesExportApproval [
	| topic msg |
	topic := AbTopic new.
	msg := topic addExportApprovalRequest: 'Export Foo?'.
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: msg approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalWithSeveralPendingAnnouncesTheNext [
	"AbChatPresenter shows a request when it is announced; after the first of several
	concurrent requests is answered, the next one must be announced so it gets shown."

	| topic first second announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	first := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	second := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: (announced includes: first).
	self assert: announced last equals: second ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testResolveApprovalWithSeveralPendingKeepsWaitingForHuman [
	"The agent may ask for several permissions at once. Answering one must leave the
	topic waiting for the others, and resume working only after the last one."

	| topic first second |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	first := topic addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	second := topic addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.

	topic resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: first approvalOption equals: AbConstants allowOnce.
	self assert: second approvalOption isNil.
	self assert: topic pendingApprovalMessage equals: second.
	self assert: topic status equals: #waitingForHuman.

	topic resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: second approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicTest >> testSendPromptDelegatesToSendPromptWithResources [

	| topic |
	topic := AbMockTopicNoPromptSend new.
	topic sendPrompt: 'hi'.
	self assert: topic messages size equals: 1.
	self assert: topic messages first text equals: 'hi'
]

{ #category : 'tests' }
AbTopicTest >> testSendPromptWithResourcesAddsHumanMessage [

	| topic |
	topic := AbMockTopicNoPromptSend new.
	topic sendPrompt: 'hello' withResources: #().
	self assert: topic messages size equals: 1.
	self assert: topic messages first sender equals: #human.
	self assert: topic messages first text equals: 'hello'
]

{ #category : 'tests' }
AbTopicTest >> testStatusChangedAnnouncementFired [

	| topic statusChanges |
	topic := AbTopic new.
	statusChanges := OrderedCollection new.
	topic announcer
		when: AbTopicStatusChanged
		do: [ :ann | statusChanges add: ann topic status ]
		for: self.
	[ topic stateMachine handleEvent: #promptSent.
	self assert: (statusChanges includes: #working) ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testStatusChangedAnnouncementUsesProvidedStatus [

	| topic announcedStatus |
	topic := AbTopic new.
	topic announcer
		when: AbTopicStatusChanged
		do: [ :ann | announcedStatus := ann status ]
		for: self.
	[ topic announceStatusChanged: #working.
	self assert: announcedStatus equals: #working ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testStatusPredicates [

	| topic |
	topic := AbTopic new.
	self assert: topic isInitial.
	self deny: topic isWorking.

	topic stateMachine handleEvent: #promptSent.
	self deny: topic isInitial.
	self assert: topic isWorking.

	topic stateMachine handleEvent: #permissionRequested.
	self assert: topic isWaitingForHuman.

	topic stateMachine handleEvent: #humanResponded.
	topic stateMachine handleEvent: #turnEnded.
	self assert: topic isEndTurn
]

{ #category : 'tests' }
AbTopicTest >> testUpdateAvailableCommandsFiresAnnouncement [

	| topic announced commands |
	topic := AbTopic new.
	announced := false.
	topic announcer
		when: AbTopicAvailableCommandsChanged
		do: [ :ann | announced := true ]
		for: self.
	commands := OrderedCollection
		with: (ACPAvailableCommand new rawValues: (Dictionary new at: 'name' put: '/help'; at: 'description' put: 'Show help'; yourself)).
	[ topic updateAvailableCommands: commands.
	self assert: announced ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testUpdateAvailableCommandsStoresCommands [

	| topic commands |
	topic := AbTopic new.
	commands := OrderedCollection
		with: (ACPAvailableCommand new rawValues: (Dictionary new at: 'name' put: '/help'; at: 'description' put: 'Show help'; yourself))
		with: (ACPAvailableCommand new rawValues: (Dictionary new at: 'name' put: '/status'; at: 'description' put: 'Show status'; yourself)).
	topic updateAvailableCommands: commands.
	self assert: topic availableCommands size equals: 2
]

{ #category : 'tests' }
AbTopicTest >> testAddErrorSystemMessageAddsSystemMessage [

	| topic |
	topic := AbTopic new.
	topic addErrorSystemMessage: 'something went wrong'.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #system.
	self assert: topic messages last text equals: 'something went wrong'
]

{ #category : 'tests' }
AbTopicTest >> testAcpRequestErrorTextFromAcpErrorWithMessageTextOnly [

	| topic err info |
	topic := AbTopic new.
	err := ACPRequestError new rpcMessage: 'invalid session'.
	info := topic acpRequestErrorTextFrom: err.
	self assert: info equals: 'invalid session'
]

{ #category : 'tests' }
AbTopicTest >> testAcpRequestErrorTextFromAcpErrorWithCode [

	| topic err info |
	topic := AbTopic new.
	err := ACPRequestError code: -32600 message: 'bad request'.
	info := topic acpRequestErrorTextFrom: err.
	self assert: info equals: 'bad request (code: -32600)'
]

{ #category : 'tests' }
AbTopicTest >> testAcpRequestErrorTextFromAcpErrorWithCodeAndData [

	| topic err info |
	topic := AbTopic new.
	err := ACPRequestError code: -32600 message: 'bad request' data: 'extra detail'.
	info := topic acpRequestErrorTextFrom: err.
	self assert: info equals: 'bad request (code: -32600) (data: extra detail)'
]

{ #category : 'tests' }
AbTopicTest >> testDoExecutePromptHandlesNetworkError [

	| topic mockSession |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [ NetworkError signal: 'connection failed' ].
	topic session: mockSession.
	topic doExecutePrompt: 'hello' withResources: #().
	self assert: topic status equals: #endTurn.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #system
]

{ #category : 'tests' }
AbTopicTest >> testDoExecutePromptHandlesFileException [

	| topic mockSession |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [
		(FileWriteError fileName: 'stdin') signal: 'pipe closed' ].
	topic session: mockSession.
	topic doExecutePrompt: 'hello' withResources: #().
	self assert: topic status equals: #endTurn.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #system
]

{ #category : 'tests' }
AbTopicTest >> testDoExecutePromptHandlesAcpRequestError [

	| topic mockSession mockClient |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockClient := MockObject new.
	mockClient on: #promptBy: verify: [
		(ACPRequestError code: -32600 message: 'agent error') signal ].
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [  ].
	mockSession on: #client verify: [ mockClient ].
	topic session: mockSession.
	topic doExecutePrompt: 'hello' withResources: #().
	self assert: topic status equals: #endTurn.
	self assert: topic messages size equals: 1.
	self assert: topic messages last sender equals: #system.
	self assert: (topic messages last text includesSubstring: 'agent error')
]

{ #category : 'tests' }
AbTopicTest >> testUpdateConfigOptionsExtractsModelCurrentValue [

	| topic options modelOption |
	topic := AbTopic new.
	modelOption := ACPConfigOption new beModelCategory.
	modelOption rawValues at: 'currentValue' put: 'claude-opus-4'.
	options := OrderedCollection with: modelOption.
	topic updateConfigOptions: options.
	self assert: topic currentModel equals: 'claude-opus-4'
]

{ #category : 'tests' }
AbTopicTest >> testUpdateConfigOptionsFiresAnnouncement [

	| topic announced announcedModel options modelOption |
	topic := AbTopic new.
	announced := false.
	topic announcer
		when: AbTopicCurrentModelChanged
		do: [ :ann |
			announced := true.
			announcedModel := ann model ]
		for: self.
	modelOption := ACPConfigOption new beModelCategory.
	modelOption rawValues at: 'currentValue' put: 'claude-sonnet-4'.
	options := OrderedCollection with: modelOption.
	[ topic updateConfigOptions: options.
	self assert: announced.
	self assert: announcedModel equals: 'claude-sonnet-4' ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicTest >> testUpdateConfigOptionsIgnoresNonModelCategory [

	| topic options modeOption |
	topic := AbTopic new.
	modeOption := ACPConfigOption new beModeCategory.
	modeOption rawValues at: 'currentValue' put: 'ask'.
	options := OrderedCollection with: modeOption.
	topic updateConfigOptions: options.
	self assert: topic currentModel isNil
]

{ #category : 'tests' }
AbTopicTest >> testWorkingDirectoryPathLoadsSrcDirectoryFromProject [

	| topic dir |
	dir := FileLocator temp / ('ab-topic-src-' , UUID new asString36).
	dir ensureCreateDirectory.
	(dir / '.project') writeStreamDo: [ :s |
		s nextPutAll: '{''srcDirectory'' : ''source''}' ].
	[
		topic := AbTopic new.
		topic workingDirectoryPath: dir fullName.
		self assert: topic workingDirectory srcDirectory equals: 'source'.
		self
			assert: topic workingDirectory sourcePath fullName
			equals: dir fullName , '/source' ]
		ensure: [ dir deleteAll ]
]

{ #category : 'tests' }
AbTopicTest >> testWorkingDirectoryPathResetsWorkingDirectoryInstance [

	| topic firstWorkDir dir |
	topic := AbTopic new.
	firstWorkDir := topic workingDirectory.
	dir := FileLocator temp / ('ab-topic-src-' , UUID new asString36).
	dir ensureCreateDirectory.
	(dir / '.project') writeStreamDo: [ :s |
		s nextPutAll: '{''srcDirectory'' : ''source''}' ].
	[
		topic workingDirectoryPath: dir fullName.
		self deny: topic workingDirectory == firstWorkDir.
		self assert: topic workingDirectory srcDirectory equals: 'source' ]
		ensure: [ dir deleteAll ]
]

{ #category : 'tests' }
AbTopicTest >> testWorkingDirectoryPathUsesDefaultSrcWhenProjectMissing [

	| topic dir |
	dir := FileLocator temp / ('ab-topic-src-' , UUID new asString36).
	dir ensureCreateDirectory.
	[
		topic := AbTopic new.
		topic workingDirectoryPath: dir fullName.
		self assert: topic workingDirectory srcDirectory equals: 'src' ]
		ensure: [ dir deleteAll ]
]

{ #category : 'tests' }
AbTopicTest >> testWorkingDirectoryPathUsesGeneratedPathByDefault [

	| topic expectedPath |
	topic := AbTopic new title: 'ab-test-topic-name'.
	expectedPath := (Smalltalk imageDirectory / 'agentic-browser'
	                 / topic workingDirectory directoryName) fullName.
	self assert: topic workingDirectoryPath equals: expectedPath
]

{ #category : 'tests' }
AbTopicTest >> testWorkingDirectoryPathUsesProvidedPathWhenSet [

	| topic customPath |
	topic := AbTopic new.
	customPath := (FileLocator temp / ('ab-topic-custom-' , UUID new asString36))
		              fullName.
	topic workingDirectoryPath: customPath.
	self assert: topic workingDirectoryPath equals: customPath
]

{ #category : 'tests' }
AbTopicTest >> testSendWithImageResourceCallsImagePrompt [

	| topic mockSession mockClient promptEntries form attachment |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockClient := MockObject new.
	mockClient
		on: #promptBy:
		verify: [ :block |
			| params |
			params := ACPPromptParams new.
			block value: params.
			promptEntries := params rawValues at: 'prompt' ifAbsent: [ #() ].
			ACPPromptResponse fromDictionary: { 'stopReason' -> 'end_turn' } asDictionary ].
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [  ].
	mockSession on: #client verify: [ mockClient ].
	topic session: mockSession.
	form := Form extent: 2@2 depth: 32.
	attachment := AbScreenshotAttachment saveForm: form forDate: (Date year: 2026 month: 5 day: 27).
	[ topic doExecutePrompt: 'hello' withResources: (OrderedCollection with: attachment).
	  self assert: (promptEntries anySatisfy: [ :entry |
		  (entry at: 'type' ifAbsent: [ '' ]) = 'image' ]) ]
		ensure: [ attachment fileReference delete ]
]

{ #category : 'tests' }
AbTopicTest >> testSendWithTextResourceCallsResourcePrompt [

	| topic mockSession mockClient promptEntries resource |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockClient := MockObject new.
	mockClient
		on: #promptBy:
		verify: [ :block |
			| params |
			params := ACPPromptParams new.
			block value: params.
			promptEntries := params rawValues at: 'prompt' ifAbsent: [ #() ].
			ACPPromptResponse fromDictionary: { 'stopReason' -> 'end_turn' } asDictionary ].
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [  ].
	mockSession on: #client verify: [ mockClient ].
	topic session: mockSession.
	resource := AbCodeMentionResource uri: 'http://example/foo' text: 'source'.
	topic doExecutePrompt: 'hello' withResources: (OrderedCollection with: resource).
	self assert: (promptEntries anySatisfy: [ :entry |
		(entry at: 'type' ifAbsent: [ '' ]) = 'resource' ])
]

{ #category : 'tests' }
AbTopicTest >> testSendWithFileAttachmentResourceCallsResourcePrompt [

	| topic mockSession mockClient promptEntries dir fileRef resource |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	mockClient := MockObject new.
	mockClient
		on: #promptBy:
		verify: [ :block |
			| params |
			params := ACPPromptParams new.
			block value: params.
			promptEntries := params rawValues at: 'prompt' ifAbsent: [ #() ].
			ACPPromptResponse fromDictionary: { 'stopReason' -> 'end_turn' } asDictionary ].
	mockSession := MockObject new.
	mockSession on: #ensureConnected verify: [  ].
	mockSession on: #client verify: [ mockClient ].
	topic session: mockSession.
	dir := FileLocator temp / ('ab-file-attach-' , UUID new asString36).
	dir ensureCreateDirectory.
	fileRef := dir / 'notes.txt'.
	fileRef writeStreamDo: [ :stream | stream nextPutAll: 'hello from file' ].
	[
		resource := AbFileAttachment fromFileReference: fileRef.
		topic doExecutePrompt: 'hello' withResources: (OrderedCollection with: resource).
		self assert: (promptEntries anySatisfy: [ :entry |
			(entry at: 'type' ifAbsent: [ '' ]) = 'resource' ]) ]
		ensure: [ dir exists ifTrue: [ dir deleteAll ] ]
]

{ #category : 'tests' }
AbTopicTest >> testSettingsReturnsCopyOfDefaultSettings [

	| topic |
	topic := AbTopic new.
	self deny: topic settings == AbSettings default.
	self
		assert: topic settings aiPermissionWaitTimeoutSeconds
		equals: AbSettings default aiPermissionWaitTimeoutSeconds.
	self
		assert: topic settings exportApprovalWaitTimeoutSeconds
		equals: AbSettings default exportApprovalWaitTimeoutSeconds.
	self
		assert: topic settings exportApprovalTimeoutOption
		equals: AbSettings default exportApprovalTimeoutOption.
	self
		assert: topic settings aiPermissionTimeoutOption
		equals: AbSettings default aiPermissionTimeoutOption
]

{ #category : 'tests' }
AbTopicTest >> testCopyForNewSessionPrefixesTitle [

	| topic copy |
	topic := AbTopic new.
	topic title: 'My Topic'.
	copy := topic copyForNewSession.
	self assert: copy title equals: '(Copy) My Topic'
]

{ #category : 'tests' }
AbTopicTest >> testCopyForNewSessionInheritsConfiguration [

	| topic copy |
	topic := AbTopic new.
	topic title: 'Original'.
	topic agentArguments: #( 'my-agent' '--flag' ).
	topic workingDirectoryPath: '/tmp/mywork'.
	topic packagePrefixes: #( 'Foo-*' 'Bar-*' ) asSet.
	topic addUpdatedExternalPackageName: 'SomePkg'.
	copy := topic copyForNewSession.
	self assert: copy agentArguments equals: #( 'my-agent' '--flag' ).
	self deny: copy agentArguments == topic agentArguments.
	self assert: copy workingDirectoryPath equals: '/tmp/mywork'.
	self assert: copy packagePrefixes equals: #( 'Foo-*' 'Bar-*' ) asSet.
	self deny: copy packagePrefixes == topic packagePrefixes.
	self assert: copy updatedExternalPackageNames equals: #( 'SomePkg' ) asSet
]

{ #category : 'tests' }
AbTopicTest >> testCopyForNewSessionCopiesSettings [

	| topic copy |
	topic := AbTopic new.
	copy := topic copyForNewSession.
	self deny: copy settings == topic settings.
	self
		assert: copy settings aiPermissionWaitTimeoutSeconds
		equals: topic settings aiPermissionWaitTimeoutSeconds
]


{ #category : 'tests' }
AbTopicTest >> testHasGoalFalseByDefault [

	self deny: AbTopic new hasGoal
]

{ #category : 'tests' }
AbTopicTest >> testHasGoalTrueAfterTopicGoalAccessed [

	| topic |
	topic := AbTopic new.
	topic topicGoal description: 'Do the thing'.
	self assert: topic hasGoal
]

{ #category : 'tests' }
AbTopicTest >> testHasGoalFalseWhenTopicGoalLazilyCreatedWithoutDescription [

	| topic |
	topic := AbTopic new.
	topic topicGoal.
	self deny: topic hasGoal
]

{ #category : 'tests' }
AbTopicTest >> testIsStalledFalseWithoutGoal [

	| topic |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	topic session client: MockObject new.
	self deny: topic isStalled
]

{ #category : 'tests' }
AbTopicTest >> testIsStalledFalseWhenNotEndTurn [

	| topic |
	topic := AbTopic new.
	topic topicGoal description: 'Do the thing'.
	topic session client: MockObject new.
	self deny: topic isStalled
]

{ #category : 'tests' }
AbTopicTest >> testIsStalledFalseWhenNotConnected [

	| topic |
	topic := AbTopic new.
	topic topicGoal description: 'Do the thing'.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	self deny: topic isStalled
]

{ #category : 'tests' }
AbTopicTest >> testIsStalledFalseWhenWithinThreshold [

	| topic |
	topic := AbTopic new.
	topic topicGoal description: 'Do the thing'.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	topic session client: MockObject new.
	topic addSystemMessage: 'still working'.
	self deny: topic isStalled
]

{ #category : 'tests' }
AbTopicTest >> testIsStalledTrueWhenThresholdElapsedWithoutResultFile [

	| topic |
	topic := AbTopic new.
	topic topicGoal description: 'Do the thing'.
	topic settings goalHavingTopicStallThresholdSeconds: 0.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	topic session client: MockObject new.
	topic addSystemMessage: 'still working'.
	self assert: topic isStalled
]

{ #category : 'tests' }
AbTopicTest >> testCopyForNewSessionClearsSessionState [

	| topic copy |
	topic := AbTopic new.
	topic title: 'Original'.
	topic addAiTextChunk: 'Hello'.
	copy := topic copyForNewSession.
	self assert: copy messages isEmpty.
	self assert: copy status equals: #initial.
	self deny: copy topicId equals: topic topicId
]
