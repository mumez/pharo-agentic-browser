Class {
	#name : 'AbTopicApprovalInteractorTest',
	#superclass : 'AbTestCase',
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbTopicApprovalInteractorTest >> setUp [

	super setUp.

	AbSettings initialize
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAbortPendingApprovalsAnnouncesEachMessageAfterAbortingAll [
	"AbChatPresenter shows the next unanswered request when it is announced, so no request
	may still be pending at the first announcement: record the options of both each time."

	| topic first second announced optionsAtAnnouncements |
	topic := AbTopic new.
	first := topic approvalInteractor addAiPermissionRequest: 'Read a?'.
	second := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	announced := OrderedCollection new.
	optionsAtAnnouncements := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann |
			announced add: ann message.
			optionsAtAnnouncements addAll: { first approvalOption. second approvalOption } ]
		for: self.
	[
	topic approvalInteractor abortPendingApprovals.
	self assert: announced asArray equals: { first. second }.
	self assert: optionsAtAnnouncements asArray equals: (Array new: 4 withAll: AbConstants disconnected) ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAbortPendingApprovalsLeavesAnsweredMessagesUntouched [

	| topic answered pending announced |
	topic := AbTopic new.
	answered := topic approvalInteractor addAiPermissionRequest: 'Read a?'.
	topic approvalInteractor resolveApproval: answered withOptionId: AbConstants allowOnce.
	pending := topic approvalInteractor addAiPermissionRequest: 'Read b?'.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor abortPendingApprovals.
	self assert: answered approvalOption equals: AbConstants allowOnce.
	self assert: announced asArray equals: { pending } ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAddAiPermissionRequestAddsMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic approvalInteractor addAiPermissionRequest: 'May I delete files?'.
	self assert: topic messages size equals: 1.
	self assert: msg isAiPermission.
	self assert: msg isApprovalRequest
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAddExportApprovalRequestAddsMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic approvalInteractor addExportApprovalRequest: 'Export package Foo?'.
	self assert: topic messages size equals: 1.
	self assert: msg isExportApproval.
	self assert: msg isApprovalRequest
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testHasPendingApprovalRequest [

	| topic |
	topic := AbTopic new.
	self deny: topic approvalInteractor hasPendingApprovalRequest.
	topic approvalInteractor addAiPermissionRequest: 'Approve?'.
	self assert: topic approvalInteractor hasPendingApprovalRequest
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testHasPendingApprovalRequestWithExportApproval [
	| topic |
	topic := AbTopic new.
	self deny: topic approvalInteractor hasPendingApprovalRequest.
	topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	self assert: topic approvalInteractor hasPendingApprovalRequest
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testPendingAiPermissionMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic approvalInteractor addAiPermissionRequest: 'Approve AI action?'.
	self assert: topic approvalInteractor pendingAiPermissionMessage equals: msg
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testPendingApprovalMessagePrefersAiPermission [

	| topic exportMsg permMsg |
	topic := AbTopic new.
	exportMsg := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	permMsg := topic approvalInteractor addAiPermissionRequest: 'Allow AI action?'.
	self assert: topic approvalInteractor pendingApprovalMessage equals: permMsg
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testPendingExportApprovalMessage [

	| topic msg |
	topic := AbTopic new.
	msg := topic approvalInteractor addExportApprovalRequest: 'Export package Foo?'.
	self assert: topic approvalInteractor pendingExportApprovalMessage equals: msg
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPackageExportFromIdleReturnsResponse [

	| topic option done |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	[ topic approvalInteractor hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPackageExportTimesOutAndRejects [

	| topic option done timedOut |
	topic := AbTopic new.
	AbSettings default exportApprovalWaitTimeoutSeconds: 0.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants rejectOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPackageExportTimeoutAnnouncesMessageUpdate [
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
	option := topic approvalInteractor requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	[ timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: (announcedApprovalOptions includes: option) ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPackageExportTimesOutUsingExportApprovalTimeoutOption [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings exportApprovalWaitTimeoutSeconds: 0.
	topic settings exportApprovalTimeoutOption: AbConstants allowAlways.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPackageExport: 'Package ''Foo'' was modified. Export now?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants allowAlways.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionAnsweredBeforeWaitingForHumanResumesWorking [
	"The request is announced before the topic starts waiting for human, so an answer may come in between."

	| topic option |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | topic approvalInteractor resolveApproval: ann message withOptionId: AbConstants allowOnce ]
		for: self.
	[
	option := topic approvalInteractor requestPermission: 'Read a?'.
	self assert: option equals: AbConstants allowOnce.
	self assert: topic status equals: #working ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionAnsweredBeforeWaitingForHumanKeepsWaitingForOthers [

	| topic other |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	other := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	topic announcer
		when: AbMessageAdded
		do: [ :ann |
			ann message == other ifFalse: [
				topic approvalInteractor resolveApproval: ann message withOptionId: AbConstants allowOnce ] ]
		for: self.
	[
	topic approvalInteractor requestPermission: 'Read b?'.
	self assert: other approvalOption isNil.
	self assert: topic status equals: #waitingForHuman ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionDisconnectedBeforeWaitingForHumanResumesWorking [

	| topic option |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | topic disconnect ]
		for: self.
	[
	option := topic approvalInteractor requestPermission: 'Read a?'.
	self assert: option equals: AbConstants disconnected.
	self assert: topic status equals: #working ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionFromDoneTransitionsToWorking [

	| topic option done |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPermission: 'Approve this action?'.
	done signal ] fork.
	[ topic approvalInteractor hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionReturnsResolvedResponse [

	| topic option done |
	topic := AbTopic new.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPermission: 'Approve this action?'.
	done signal ] fork.
	[ topic approvalInteractor hasPendingApprovalRequest ] whileFalse: [
		(Delay forMilliseconds: 1) wait ].
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	done waitTimeoutMilliseconds: 1000.
	self assert: option equals: AbConstants allowOnce
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionTimesOutUsingTopicSettings [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings aiPermissionWaitTimeoutSeconds: 0.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPermission: 'Approve this action?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testRequestPermissionTimesOutUsingAiPermissionTimeoutOption [

	| topic option done timedOut |
	topic := AbTopic new.
	topic settings aiPermissionWaitTimeoutSeconds: 0.
	topic settings aiPermissionTimeoutOption: AbConstants allowAlways.
	done := Semaphore new.
	[
	option := topic approvalInteractor requestPermission: 'Approve this action?'.
	done signal ] fork.
	timedOut := done waitTimeoutMilliseconds: 200.
	self deny: timedOut.
	self assert: option equals: AbConstants allowAlways.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAiPermissionTimeoutWithSeveralPendingKeepsWaitingForHuman [

	| topic timedOut pending |
	topic := AbTopic new.
	topic settings aiPermissionTimeoutOption: AbConstants allowAlways.
	topic stateMachine handleEvent: #promptSent.
	timedOut := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.

	topic approvalInteractor respondAiPermissionOnTimeout: timedOut.
	self assert: timedOut approvalOption equals: AbConstants allowAlways.
	self assert: topic status equals: #waitingForHuman.
	self assert: topic approvalInteractor pendingApprovalMessage equals: pending
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAiPermissionTimeoutWithSeveralPendingAnnouncesTheNextPending [

	| topic timedOut pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	timedOut := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor respondAiPermissionOnTimeout: timedOut.
	self assert: announced last equals: pending ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAiPermissionTimeoutOfLastPendingResumesWorking [

	| topic answered timedOut |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	timedOut := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants allowOnce.

	topic approvalInteractor respondAiPermissionOnTimeout: timedOut.
	self assert: timedOut approvalOption equals: topic settings aiPermissionTimeoutOption.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAiPermissionTimeoutOfAlreadyAnsweredMessageKeepsItsAnswer [
	"The human may answer just before the timeout fires."

	| topic answered |
	topic := AbTopic new.
	topic settings aiPermissionTimeoutOption: AbConstants rejectOnce.
	topic stateMachine handleEvent: #promptSent.
	answered := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	topic approvalInteractor resolveApproval: answered withOptionId: AbConstants allowOnce.

	topic approvalInteractor respondAiPermissionOnTimeout: answered.
	self assert: answered approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testAiPermissionTimeoutOfAlreadyAnsweredMessageWithSeveralPendingDoesNotAnnounceTheNextAgain [
	"The human answers the first request (which announces the second), then the first request's timeout fires."

	| topic answered pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: (announced occurrencesOf: pending) equals: 1.

	topic approvalInteractor respondAiPermissionOnTimeout: answered.
	self assert: (announced occurrencesOf: pending) equals: 1.
	self assert: answered approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #waitingForHuman ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testExportApprovalTimeoutWhileWaitingForHumanKeepsWaitingForHuman [
	"Export approvals never make the agent wait, so their timeout must not resume working."

	| topic exportApproval aiPermission |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.

	topic approvalInteractor respondExportOnTimeout: exportApproval.
	self assert: exportApproval approvalOption equals: topic settings exportApprovalTimeoutOption.
	self assert: aiPermission approvalOption isNil.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalAllowAlways [

	| topic msg |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	msg := AbMessage aiPermissionRequestText: 'May I modify DBAdapter?'.
	topic messages add: msg.
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: msg approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalRejectOnce [

	| topic msg |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	msg := AbMessage aiPermissionRequestText: 'May I delete files?'.
	topic messages add: msg.
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: msg approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testPendingApprovalMessageWithId [

	| topic answered pending |
	topic := AbTopic new.
	answered := topic approvalInteractor addAiPermissionRequest: 'Read a?'.
	answered approvalOption: AbConstants allowOnce.
	pending := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	self assert: (topic approvalInteractor pendingApprovalMessageWithId: pending id) equals: pending.
	self assert: (topic approvalInteractor pendingApprovalMessageWithId: answered id) isNil.
	self assert: (topic approvalInteractor pendingApprovalMessageWithId: 'no-such-id') isNil
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalOfAlreadyAnsweredMessageAnnouncesTheNextPending [
	"The human clicks on a request a timeout has just answered: the click must still
	bring the next pending request to the screen."

	| topic answered pending announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants rejectOnce.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: announced last equals: pending ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalOfAlreadyAnsweredMessageKeepsItsAnswer [
	"The request on screen may have been answered by a timeout before the human clicks."

	| topic answered pending |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	answered := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	pending := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	answered approvalOption: AbConstants rejectOnce.

	topic approvalInteractor resolveApproval: answered withOptionId: AbConstants allowOnce.
	self assert: answered approvalOption equals: AbConstants rejectOnce.
	self assert: pending approvalOption isNil
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalWithOptionIdAnswersTheGivenMessage [
	"An export approval may be on screen while an older AI permission request is pending:
	the answer must go to the request the human is looking at."

	| topic exportApproval aiPermission |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.

	topic approvalInteractor resolveApproval: exportApproval withOptionId: AbConstants rejectOnce.
	self assert: exportApproval approvalOption equals: AbConstants rejectOnce.
	self assert: aiPermission approvalOption isNil.
	self assert: topic status equals: #waitingForHuman
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalOfLastAiPermissionResumesWorkingWithExportApprovalPending [
	"Only AI permission requests make the agent wait: once none is left, the topic must
	resume working even if an export approval is still pending, so #turnEnded is not lost."

	| topic aiPermission exportApproval announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	exportApproval := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	aiPermission := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor resolveApproval: aiPermission withOptionId: AbConstants allowOnce.
	self assert: topic status equals: #working.
	self assert: exportApproval approvalOption isNil.
	self assert: announced last equals: exportApproval ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalWhenNotWaitingForHumanDoesNotChangeState [

	| topic msg |
	topic := AbTopic new.
	msg := AbMessage aiPermissionRequestText: 'Export?'.
	topic messages add: msg.
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveCurrentPendingApprovalWithOptionId [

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
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: msg approvalOption equals: AbConstants allowOnce.
	self assert: topic status equals: #working
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveCurrentPendingApprovalWithOptionIdResolvesExportApproval [
	| topic msg |
	topic := AbTopic new.
	msg := topic approvalInteractor addExportApprovalRequest: 'Export Foo?'.
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: msg approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #initial
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalWithSeveralPendingAnnouncesTheNext [
	"AbChatPresenter shows a request when it is announced; after the first of several
	concurrent requests is answered, the next one must be announced so it gets shown."

	| topic first second announced |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	first := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	second := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.
	announced := OrderedCollection new.
	topic announcer
		when: AbMessageAdded
		do: [ :ann | announced add: ann message ]
		for: self.
	[
	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: (announced includes: first).
	self assert: announced last equals: second ]
		ensure: [ topic announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicApprovalInteractorTest >> testResolveApprovalWithSeveralPendingKeepsWaitingForHuman [
	"The agent may ask for several permissions at once. Answering one must leave the
	topic waiting for the others, and resume working only after the last one."

	| topic first second |
	topic := AbTopic new.
	topic stateMachine handleEvent: #promptSent.
	first := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read a?' options: AbConstants defaultApprovalOptions.
	second := topic approvalInteractor addAiPermissionRequestAndWaitForHuman: 'Read b?' options: AbConstants defaultApprovalOptions.

	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants allowOnce.
	self assert: first approvalOption equals: AbConstants allowOnce.
	self assert: second approvalOption isNil.
	self assert: topic approvalInteractor pendingApprovalMessage equals: second.
	self assert: topic status equals: #waitingForHuman.

	topic approvalInteractor resolveCurrentPendingApprovalWithOptionId: AbConstants rejectOnce.
	self assert: second approvalOption equals: AbConstants rejectOnce.
	self assert: topic status equals: #working
]
