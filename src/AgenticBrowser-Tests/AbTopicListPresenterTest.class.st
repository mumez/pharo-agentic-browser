Class {
	#name : 'AbTopicListPresenterTest',
	#superclass : 'AbTestCase',
	#instVars : [
		'presenter',
		'topic'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'accessing' }
AbTopicListPresenterTest >> presenter: aPresenter [

	presenter := aPresenter
]

{ #category : 'running' }
AbTopicListPresenterTest >> setUp [

	super setUp.
	self presenter: AbTopicListPresenter new.
	self topic: (self newTopic: 'TestTopic').
]

{ #category : 'running' }
AbTopicListPresenterTest >> tearDown [

	presenter release.
	super tearDown
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testApplyUpdatedExternalPackagesForAddsPrefixesAndClearsPendingList [

	topic addUpdatedExternalPackageName: 'AgenticBrowser-Core'.
	presenter applyUpdatedExternalPackagesFor: topic.
	self assert: (topic hasPackagePrefix: 'AgenticBrowser-Core').
	self assert: topic updatedExternalPackageNames isEmpty
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testApplyUpdatedExternalPackagesForWithNoPendingPackagesAddsMessage [

	presenter applyUpdatedExternalPackagesFor: topic.
	self assert: (topic messages anySatisfy: [ :m |
		m sender = #system and: [
			m text includesSubstring: 'No externally updated packages' ] ])
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testAutoExportPreconditionsForNewTopic [

	"Verifies the preconditions for the auto-export path in onPackagePrefixSet:.
	 A freshly-created topic with a matching prefix has:
	   - at least one matching package
	   - no existing working directory on disk
	 The actual export (SisServer call) is verified in the integration smoke test."

	topic addPackagePrefix: 'AgenticBrowser-*'.
	self assert: topic matchingPackageNames notEmpty.
	self deny: topic workingDirectory path exists
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testIconForEndTurnTopic [

	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	self assert: (presenter iconNameFor: topic) equals: #greenCircle
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testIconForInitialTopic [

	self assert: (presenter iconNameFor: topic) equals: #blueCircle
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testIconForWaitingForHumanTopic [

	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #permissionRequested.
	self assert: (presenter iconNameFor: topic) equals: #question
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testIconForWorkingTopic [

	topic stateMachine handleEvent: #promptSent.
	self assert: (presenter iconNameFor: topic) equals: #sparkle
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testOnClearSessionIdRequestClearsSelectedTopicSession [

	| topicListMock mockClient |
	topic session sessionId: 'session-1'.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ ].
	topic session client: mockClient.
	topicListMock := MockObject new.
	topicListMock on: #selectedItem verify: [ topic ].
	presenter instVarNamed: 'topicList' put: topicListMock.

	presenter onClearSessionIdRequest.

	self verify: topicListMock.
	self verify: mockClient.
	self assert: topic sessionId isNil
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testOnPackagePrefixSetEmptyPrefixAddsNewProjectMessage [

	topic packagePrefixes: Set new.
	presenter onPackagePrefixSet: topic.
	self assert: (topic messages anySatisfy: [ :m |
		m sender = #system and: [ m text includesSubstring: 'new project' ] ])
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testOnPackagePrefixSetNoMatchAddsSystemMessage [

	topic addPackagePrefix: 'NonExistentXYZ99-*'.
	presenter onPackagePrefixSet: topic.
	self assert: (topic messages anySatisfy: [ :m |
		m sender = #system and: [ m text includesSubstring: 'No packages match' ] ])
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testOnSetWorkingDirectorySetsWorkingDirectoryPath [

	| testPath |
	testPath := '/tmp/test-working-dir'.
	topic workingDirectoryPath: testPath.
	self assert: topic workingDirectoryPath equals: testPath
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testSortedTopicsByLastUpdatedNewestFirst [

	| older newer sorted |
	older := self newTopic: 'Older'.
	older addSystemMessage: 'first'.
	(Delay forMilliseconds: 1) wait.
	newer := self newTopic: 'Newer'.
	newer addSystemMessage: 'second'.
	presenter sortMode: #lastUpdated.
	sorted := presenter sortedTopics: {
			          older.
			          newer }.
	self assert: sorted first equals: newer.
	self assert: sorted second equals: older
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testSortedTopicsByTitle [

	| alpha beta sorted |
	alpha := self newTopic: 'Alpha'.
	beta := self newTopic: 'Beta'.
	presenter sortMode: #title.
	sorted := presenter sortedTopics: {
			          beta.
			          alpha }.
	self assert: sorted first equals: alpha.
	self assert: sorted second equals: beta
]

{ #category : 'private' }
AbTopicListPresenterTest >> newTopic: aString lastUpdated: aDateAndTime [

	| newTopic |
	newTopic := self newTopic: aString.
	newTopic addSystemMessage: 'message'.
	newTopic messages first instVarNamed: 'lastUpdated' put: aDateAndTime.
	^ newTopic
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testCompareByLastUpdatedNewerBeforeOlder [

	| older newer |
	older := self newTopic: 'Older' lastUpdated: (DateAndTime year: 2026 month: 1 day: 1).
	newer := self newTopic: 'Newer' lastUpdated: (DateAndTime year: 2026 month: 1 day: 2).
	self assert: (presenter compareByLastUpdated: newer with: older).
	self deny: (presenter compareByLastUpdated: older with: newer)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testCompareByLastUpdatedUpdatedBeforeNeverUpdated [

	| updated neverUpdated |
	updated := self newTopic: 'Updated' lastUpdated: (DateAndTime year: 2026 month: 1 day: 1).
	neverUpdated := self newTopic: 'NeverUpdated'.
	self assert: (presenter compareByLastUpdated: updated with: neverUpdated).
	self deny: (presenter compareByLastUpdated: neverUpdated with: updated)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testCompareByLastUpdatedByTitleWhenNeitherUpdated [

	| alpha beta |
	alpha := self newTopic: 'Alpha'.
	beta := self newTopic: 'Beta'.
	self assert: (presenter compareByLastUpdated: alpha with: beta).
	self deny: (presenter compareByLastUpdated: beta with: alpha)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testCompareByLastUpdatedByTitleWhenUpdatedAtSameTime [

	| time alpha beta |
	time := DateAndTime year: 2026 month: 1 day: 1.
	alpha := self newTopic: 'Alpha' lastUpdated: time.
	beta := self newTopic: 'Beta' lastUpdated: time.
	self assert: (presenter compareByLastUpdated: alpha with: beta).
	self deny: (presenter compareByLastUpdated: beta with: alpha)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testTopicListLabelForIncludesAgentName [

	topic agentArguments: #( 'opencode' ).
	self assert: (presenter topicListLabelFor: topic) equals: 'ab-test-TestTopic (opencode)'.

	topic agentArguments: #( 'claude-agent-acp' ).
	self assert: (presenter topicListLabelFor: topic) equals: 'ab-test-TestTopic (claude-agent-acp)'
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testTopicListLabelForReturnsIconAndTitle [

	topic agentArguments: #(  ).
	self assert: (presenter topicListLabelFor: topic) equals: 'ab-test-TestTopic'
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testRefreshAfterTopicAddedShowsNewTopic [

	| manager newTopic |
	manager := AbTopicManager forTest.
	presenter topicManager: manager.
	presenter subscribeToTopicManager.

	newTopic := self newTopic: 'SyncedTopic'.
	manager addTopic: newTopic.
	presenter refresh.

	self assert: (presenter topicList items includes: newTopic)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testTopicAddedAnnouncerSubscriptionIsRegistered [
	"Verify that AbTopicAdded subscription is wired on the manager announcer"

	| manager |
	manager := AbTopicManager forTest.
	presenter topicManager: manager.
	presenter subscribeToTopicManager.

	self assert: (manager announcer subscriptions subscriptions
		anySatisfy: [ :s | s announcementClass = AbTopicAdded ])
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testPresenterUpdatesTopicManagerOnAbTopicManagerLoaded [

	| newManager |
	presenter topicManager: AbTopicManager forTest.
	presenter subscribeToTopicManager.
	newManager := AbTopicManager new.
	AbTopicManager announcer announce: (AbTopicManagerLoaded topicManager: newManager).
	self assert: presenter topicManager == newManager
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testPresenterUnsubscribesFromOldTopicManagerAfterLoad [

	| oldManager newManager newTopic received |
	oldManager := AbTopicManager forTest.
	presenter topicManager: oldManager.
	presenter subscribeToTopicManager.
	newManager := AbTopicManager new.
	received := false.
	AbTopicManager announcer announce: (AbTopicManagerLoaded topicManager: newManager).
	newTopic := self newTopic: 'OldManagerTopic'.
	oldManager addTopic: newTopic.
	"If still subscribed to oldManager, topicList items would change"
	self deny: (presenter topicList items includes: newTopic)
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testUnsubscribeFromTopicManagerAlsoUnsubscribesFromClassAnnouncer [

	| newManager |
	presenter topicManager: AbTopicManager forTest.
	presenter subscribeToTopicManager.
	presenter unsubscribeFromTopicManager.
	newManager := AbTopicManager new.
	AbTopicManager announcer announce: (AbTopicManagerLoaded topicManager: newManager).
	self deny: presenter topicManager == newManager
]

{ #category : 'private' }
AbTopicListPresenterTest >> selectTopicInList [

	| mock |
	mock := MockObject new.
	mock on: #selectedItem verify: [ topic ].
	presenter instVarNamed: 'topicList' put: mock
]

{ #category : 'private' }
AbTopicListPresenterTest >> reviewByCritItem [

	| items |
	items := presenter buildTopicContextMenu menuGroups flatCollect: [ :group | group menuItems ].
	^ items detect: [ :item | item name = 'Review by crit' ] ifNone: [ nil ]
]

{ #category : 'private' }
AbTopicListPresenterTest >> prepareCritDirectoryWithoutConfig [

	| dir |
	dir := FileLocator temp / ('ab-menu-crit-' , UUID new asString36).
	dir ensureCreateDirectory.
	(dir / '.git') ensureCreateDirectory.
	topic workingDirectoryPath: dir fullName.
	^ dir
]

{ #category : 'private' }
AbTopicListPresenterTest >> prepareCritDirectory [

	| dir |
	dir := self prepareCritDirectoryWithoutConfig.
	(AbCritConfigFile in: dir) writePort: 9080.
	^ dir
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testOpenCritReviewUrlOpensWebBrowser [

	| opener |
	opener := MockObject new.
	opener on: #open: with: 'http://localhost:9080/'.
	presenter webBrowserOpener: opener.
	presenter openCritReviewUrl: 'http://localhost:9080/'.
	opener verifyIn: self
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testWebBrowserOpenerDefaultsToAbWebBrowserOpener [

	self assert: presenter webBrowserOpener class equals: AbWebBrowserOpener
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsEnabledWithoutCritConfig [

	| dir item |
	AbSettings initialize.
	AbSettings default useCrit: true.
	dir := self prepareCritDirectoryWithoutConfig.
	topic stateMachine
		handleEvent: #promptSent;
		handleEvent: #turnEnded.
	self selectTopicInList.
	[
		item := self reviewByCritItem.
		self assert: item notNil.
		self assert: item isEnabled
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsAbsentWhenUnavailable [

	| dir groups |
	AbSettings initialize.
	dir := self prepareCritDirectory.
	AbSettings default useCrit: false.
	self selectTopicInList.
	[
		groups := presenter buildTopicContextMenu menuGroups.
		self deny: ((groups flatCollect: [ :group | group menuItems ]) anySatisfy: [ :item | item name = 'Review by crit' ]).
		self deny: (groups anySatisfy: [ :group | group menuItems isEmpty ])
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsInItsOwnGroup [

	| dir critGroup |
	AbSettings initialize.
	AbSettings default useCrit: true.
	dir := self prepareCritDirectory.
	self selectTopicInList.
	[
		critGroup := presenter buildTopicContextMenu menuGroups detect: [ :group |
			group menuItems anySatisfy: [ :item | item name = 'Review by crit' ] ].
		self assert: critGroup menuItems size equals: 1
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsDisabledWhileTopicIsInitial [

	| dir item |
	AbSettings initialize.
	AbSettings default useCrit: true.
	dir := self prepareCritDirectory.
	self selectTopicInList.
	[
		item := self reviewByCritItem.
		self assert: item notNil.
		self deny: item isEnabled
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsEnabledWhenTopicIsEndTurn [

	| dir item |
	AbSettings initialize.
	AbSettings default useCrit: true.
	dir := self prepareCritDirectory.
	topic stateMachine
		handleEvent: #promptSent;
		handleEvent: #turnEnded.
	self selectTopicInList.
	[
		item := self reviewByCritItem.
		self assert: item notNil.
		self assert: item isEnabled
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'tests' }
AbTopicListPresenterTest >> testReviewByCritIsDisabledWhileTopicIsWorking [

	| dir item |
	AbSettings initialize.
	AbSettings default useCrit: true.
	dir := self prepareCritDirectory.
	topic stateMachine handleEvent: #promptSent.
	self selectTopicInList.
	[
		item := self reviewByCritItem.
		self assert: item notNil.
		self deny: item isEnabled
	] ensure: [
		dir exists ifTrue: [ dir deleteAll ].
		AbSettings initialize ]
]

{ #category : 'accessing' }
AbTopicListPresenterTest >> topic: anAbTopic [

	topic := anAbTopic
]
