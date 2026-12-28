Class {
	#name : 'AbTopicManagerTest',
	#superclass : 'AbTestCase',
	#instVars : [
		'originalDefault'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbTopicManagerTest >> setUp [

	super setUp.
	"Read the variable directly: AbTopicManager default would create a default when there is none."
	self originalDefault: (AbTopicManager instVarNamed: 'default')
]

{ #category : 'running' }
AbTopicManagerTest >> tearDown [
	"Restore the default for tests that swap it. defaultLoaded: tears down the swapped-in manager and restarts the original."

	(AbTopicManager instVarNamed: 'default') == self originalDefault ifFalse: [
		AbTopicManager defaultLoaded: self originalDefault ].
	super tearDown
]

{ #category : 'accessing' }
AbTopicManagerTest >> originalDefault [

	^ originalDefault
]

{ #category : 'accessing' }
AbTopicManagerTest >> originalDefault: anAbTopicManager [

	originalDefault := anAbTopicManager
]

{ #category : 'tests' }
AbTopicManagerTest >> testAddTopic [

	| manager topic |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Test topic'.
	manager addTopic: topic.
	self assert: (manager topics includes: topic)
]

{ #category : 'tests' }
AbTopicManagerTest >> testAddTopicAnnouncesAbTopicAdded [

	| manager topic received |
	manager := AbTopicManager forTest.
	received := nil.
	manager announcer
		when: AbTopicAdded
		do: [ :ann | received := ann topic ]
		for: self.
	[ topic := self newTopic: 'Test'.
	manager addTopic: topic.
	self assert: received == topic ]
		ensure: [ manager announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testAbTopicAddedClassTopicConstructor [

	| topic announcement |
	topic := self newTopic: 'Test topic'.
	announcement := AbTopicAdded topic: topic.
	self assert: announcement class equals: AbTopicAdded.
	self assert: announcement topic == topic
]

{ #category : 'tests' }
AbTopicManagerTest >> testAbTopicRemovedClassTopicConstructor [

	| topic announcement |
	topic := self newTopic: 'Test topic'.
	announcement := AbTopicRemoved topic: topic.
	self assert: announcement class equals: AbTopicRemoved.
	self assert: announcement topic == topic
]

{ #category : 'tests' }
AbTopicManagerTest >> testAtReturnsTopicByTopicId [

	| manager topic |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Lookup topic by at:'.
	manager addTopic: topic.
	self assert: (manager at: topic topicId) == topic
]

{ #category : 'tests' }
AbTopicManagerTest >> testCleanupAllTopicsStopsWatchersAndUnsubscribesWorkingDirectories [

	| manager topic hasSubscription |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Cleanup topic'.
	manager addTopic: topic.
	topic startWatching.
	hasSubscription := SisServer current announcer subscriptions subscriptions
		anySatisfy: [ :each | each subscriber == topic workingDirectory ].
	self assert: topic relatedPackagesWatcher isWatching.
	self assert: hasSubscription.
	[
	manager cleanupAllTopics.
	hasSubscription := SisServer current announcer subscriptions subscriptions
		anySatisfy: [ :each | each subscriber == topic workingDirectory ].
	self deny: topic relatedPackagesWatcher isWatching.
	self deny: hasSubscription ]
		ensure: [ topic stopWatching ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testResetStaleConnectionsClearsClientWithoutStoppingWatchers [

	| manager topic session mockClient |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Reset stale connection'.
	manager addTopic: topic.
	topic startWatching.
	session := topic session.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ ].
	session client: mockClient.
	session sessionId: 'preserved-session'.
	[
	manager resetStaleConnections.
	self assert: session client isNil.
	self assert: session sessionId equals: 'preserved-session'.
	self assert: topic relatedPackagesWatcher isWatching ]
		ensure: [ topic stopWatching ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testResetStaleConnectionsIgnoresErrorsFromDeadConnections [

	| manager topic session mockClient |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Dead pipe on resume'.
	manager addTopic: topic.
	session := topic session.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ (FileWriteError fileName: 'stdin') signal: 'pipe closed' ].
	session client: mockClient.

	manager resetStaleConnections.

	self assert: session client isNil
]

{ #category : 'tests' }
AbTopicManagerTest >> testCleanupForImageQuitDisconnectsBelowChildWatcherPriority [

	| manager topic mockClient disconnectPriority done |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Quit cleanup priority'.
	manager addTopic: topic.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ disconnectPriority := Processor activePriority ].
	topic session client: mockClient.
	done := Semaphore new.
	"Mimic SessionManager>>snapshot:andQuit:, which runs shutDown: at timingPriority - 1"
	[
	manager cleanupForImageQuit.
	done signal ] forkAt: Processor timingPriority - 1.
	done wait.
	self assert: disconnectPriority < Processor highIOPriority
]

{ #category : 'tests' }
AbTopicManagerTest >> testStartUpTrueResetsStaleConnectionsOnDefaultManager [

	| topic session mockClient |
	AbTopicManager default: AbTopicManager new.
	topic := self newTopic: 'Stale on resume'.
	AbTopicManager default addTopic: topic.
	session := topic session.
	mockClient := MockObject new.
	mockClient on: #disconnect verify: [ ].
	session client: mockClient.
	AbTopicManager startUp: true.
	self assert: session client isNil
]

{ #category : 'tests' }
AbTopicManagerTest >> testStartUpFalseDoesNotResetStaleConnections [

	| topic session mockClient |
	AbTopicManager default: AbTopicManager new.
	topic := self newTopic: 'Not resuming'.
	AbTopicManager default addTopic: topic.
	session := topic session.
	mockClient := MockObject new.
	session client: mockClient.
	AbTopicManager startUp: false.
	self assert: session client == mockClient
]

{ #category : 'tests' }
AbTopicManagerTest >> testShutDownDoesNothingWhenDefaultIsNil [

	AbTopicManager default: nil.
	AbTopicManager shutDown: true.
	self assert: (AbTopicManager instVarNamed: 'default') isNil
]

{ #category : 'tests' }
AbTopicManagerTest >> testShutDownSavesTopicManagerWhenDefaultExists [

	| backupBytes file topic manager reloaded |
	file := AbTopicManager defaultFileReference.
	backupBytes := file exists ifTrue: [ file binaryReadStream upToEnd ] ifFalse: [ nil ].
	manager := AbTopicManager new.
	topic := self newTopic: 'Shutdown save topic'.
	manager addTopic: topic.
	AbTopicManager default: manager.
	[
	AbTopicManager shutDown: true.
	reloaded := AbTopicManager loadFrom: file.
	self assert: reloaded topics first title equals: topic title ]
		ensure: [
			backupBytes
				ifNil: [ file ensureDelete ]
				ifNotNil: [ file binaryWriteStreamDo: [ :s | s nextPutAll: backupBytes ] ] ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testDefaultFileReferenceIsInAgenticBrowserDirectory [

	| file |
	file := AbTopicManager defaultFileReference.
	self assert: (file fullName includesSubstring: 'agentic-browser').
	self assert: (file fullName endsWith: 'ab-topics.fuel')
]

{ #category : 'tests' }
AbTopicManagerTest >> testDefaultReturnsSameInstance [

	self assert: AbTopicManager default == AbTopicManager default
]

{ #category : 'tests' }
AbTopicManagerTest >> testInitializeStopsActiveWatchersBeforeReset [

	| topic watcher |
	AbTopicManager default: AbTopicManager new.
	topic := self newTopic: 'Orphan during init'.
	AbTopicManager default addTopic: topic.
	topic startWatching.
	watcher := topic relatedPackagesWatcher.
	self assert: watcher isWatching.
	AbTopicManager initialize.
	self deny: watcher isWatching
]

{ #category : 'tests' }
AbTopicManagerTest >> testForTestReturnsSameInstance [

	self assert: AbTopicManager forTest == AbTopicManager forTest
]

{ #category : 'private' }
AbTopicManagerTest >> withInitialTopicTitled: aString do: aBlock [
	"Evaluate aBlock with a temporary directory while the default file of AbInitialTopicsLoader is a test file describing one topic."

	AbInitialTopicsLoader fileName: 'ab-test-init.json'.
	[
	| initialTopicsFile |
	initialTopicsFile := AbInitialTopicsLoader defaultFileReference.
	initialTopicsFile parent ensureCreateDirectory.
	initialTopicsFile ensureDelete.
	initialTopicsFile writeStreamDo: [ :stream |
		stream nextPutAll: ('\{"initialTopics": [\{"title": "{1}"\}]\}' format: { aString }) ].
	self withTempDirectoryDo: aBlock ] ensure: [
		AbInitialTopicsLoader defaultFileReference ensureDelete.
		AbInitialTopicsLoader fileName: nil ]
]

{ #category : 'asserting' }
AbTopicManagerTest >> assertDefaultTopicTitles: anArray [

	self assert: (AbTopicManager default topics collect: [ :each | each title ]) equals: anArray
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultAddsInitialTopicsWhenPersistenceFileDoesNotExist [

	AbTopicManager default: AbTopicManager new.
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		AbTopicManager loadDefaultFrom: root / 'missing.fuel'.
		self assertDefaultTopicTitles: #( 'ab-test-Initial' ) ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultAddsInitialTopicsWhenThereIsNoDefault [

	AbTopicManager default: nil.
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		AbTopicManager loadDefaultFrom: root / 'missing.fuel'.
		self assertDefaultTopicTitles: #( 'ab-test-Initial' ) ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultWithInitialTopicsStartsMonitoringAndAnnouncesAbTopicManagerLoaded [

	| previousDefault received |
	previousDefault := AbTopicManager new.
	previousDefault startMonitoring.
	AbTopicManager default: previousDefault.
	AbTopicManager announcer when: AbTopicManagerLoaded do: [ :ann | received := ann topicManager ] for: self.
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		AbTopicManager loadDefaultFrom: root / 'missing.fuel'.
		self assert: received identicalTo: AbTopicManager default.
		self assert: AbTopicManager default isMonitoring.
		self deny: previousDefault isMonitoring ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultDoesNotAddInitialTopicsWhenDefaultHasTopics [

	| manager |
	manager := AbTopicManager new.
	AbTopicManager default: manager.
	manager addTopic: (self newTopic: 'Existing').
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		AbTopicManager loadDefaultFrom: root / 'missing.fuel'.
		self assert: AbTopicManager default identicalTo: manager.
		self assertDefaultTopicTitles: #( 'ab-test-Existing' ) ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultDoesNotAddInitialTopicsWhenPersistenceFileExists [
	"An empty saved manager means the user removed all topics, so the initial ones must not come back."

	AbTopicManager default: AbTopicManager new.
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		| file |
		file := root / 'ab-topics.fuel'.
		AbTopicManager new saveTo: file.
		AbTopicManager loadDefaultFrom: file.
		self assert: AbTopicManager default topics isEmpty ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadDefaultHasNoTopicsWhenNeitherFileExists [

	AbTopicManager default: AbTopicManager new.
	self withInitialTopicTitled: 'ab-test-Initial' do: [ :root |
		AbInitialTopicsLoader defaultFileReference ensureDelete.
		AbTopicManager loadDefaultFrom: root / 'missing.fuel'.
		self assert: AbTopicManager default topics isEmpty ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadFromRestoresTopicStatus [

	| manager topic file loaded |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'End turn topic'.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	manager addTopic: topic.
	file := FileReference newTempFilePrefix: 'ab-topics-status-' suffix: '.fuel'.
	[
	manager saveTo: file.
	loaded := AbTopicManager loadFrom: file.
	self assert: loaded topics first status equals: #endTurn ]
		ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadFromRestoresWorkingDirectoryPath [

	| manager topic path file loaded |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Path topic'.
	path := (FileLocator temp / ('ab-path-test-' , UUID new asString36)) fullName.
	topic workingDirectoryPath: path.
	manager addTopic: topic.
	file := FileReference newTempFilePrefix: 'ab-topics-path-' suffix: '.fuel'.
	[
	manager saveTo: file.
	loaded := AbTopicManager loadFrom: file.
	self assert: loaded topics first workingDirectoryPath equals: path ]
		ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testRemoveTopic [

	| manager topic |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Test topic'.
	manager addTopic: topic.
	manager removeTopic: topic.
	self deny: (manager topics includes: topic)
]

{ #category : 'tests' }
AbTopicManagerTest >> testRemoveTopicAnnouncesAbTopicRemoved [

	| manager topic removedAnnouncementClass received |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Test topic'.
	manager addTopic: topic.
	removedAnnouncementClass := Smalltalk at: #AbTopicRemoved ifAbsent: [ nil ].
	self assert: removedAnnouncementClass notNil.
	received := nil.
	manager announcer
		when: removedAnnouncementClass
		do: [ :ann | received := ann topic ]
		for: self.
	[
	manager removeTopic: topic.
	self assert: received == topic ]
		ensure: [ manager announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testRemoveTopicStopsrelatedPackagesWatcher [

	| manager topic |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Test topic'.
	manager addTopic: topic.
	topic startWatching.
	self assert: topic relatedPackagesWatcher isWatching.
	[
	manager removeTopic: topic.
	self deny: topic relatedPackagesWatcher isWatching ]
		ensure: [ topic stopWatching ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testRemoveTopicUnsubscribesWorkingDirectoryFromSisServer [

	| manager topic hasSubscription |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Test topic'.
	manager addTopic: topic.
	topic startWatching.
	hasSubscription := SisServer current announcer subscriptions subscriptions
		anySatisfy: [ :each | each subscriber == topic workingDirectory ].
	self assert: hasSubscription.
	[
	manager removeTopic: topic.
	hasSubscription := SisServer current announcer subscriptions subscriptions
		anySatisfy: [ :each | each subscriber == topic workingDirectory ].
	self deny: hasSubscription ]
		ensure: [ topic stopWatching ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testSaveToAndLoadFromRoundTrip [

	| manager topic file loaded |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Persisted topic'.
	manager addTopic: topic.
	file := FileReference newTempFilePrefix: 'ab-topics-test-' suffix: '.fuel'.
	[
	manager saveTo: file.
	loaded := AbTopicManager loadFrom: file.
	self assert: loaded topics size equals: 1.
	self assert: loaded topics first title equals: 'ab-test-Persisted topic'.
	self assert: loaded topics first topicId equals: topic topicId.
	self assert: (loaded instVarNamed: 'announcer') isNil ]
		ensure: [ file ensureDelete ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testSessionClientIsNilAndSessionIdIsPreservedAfterFuelRoundTrip [

	| topic session bytes materialized |
	topic := self newTopic: 'Session round-trip'.
	session := topic session.
	"Simulate a connected state by manually setting non-nil stand-ins"
	session client: 'fake-client'.
	session sessionId: 'fake-session-id'.
	bytes := FLSerializer serializeToByteArray: topic.
	materialized := FLMaterializer materializeFromByteArray: bytes.
	self assert: materialized session client isNil.
	self assert: materialized session sessionId equals: 'fake-session-id'
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicForWorkingDirectoryPath [

	| manager topic path |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Path Lookup'.
	path := (FileLocator temp / ('ab-topic-path-' , UUID new asString36)) fullName.
	topic workingDirectoryPath: path.
	manager addTopic: topic.
	self assert: (manager topicForWorkingDirectoryPath: path) == topic
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicLazyInstVarsAreNilAfterFuelRoundTrip [

	| topic bytes materialized |
	topic := self newTopic: 'Lazy instVars'.
	"Force-create the lazy instVars so they are non-nil before serialization"
	topic announcer.
	topic workingDirectory.
	topic relatedPackagesWatcher.
	topic approvalInteractor.
	topic logger.
	bytes := FLSerializer serializeToByteArray: topic.
	materialized := FLMaterializer materializeFromByteArray: bytes.
	self assert: (materialized instVarNamed: 'announcer') isNil.
	self assert: (materialized instVarNamed: 'workingDirectory') isNil.
	self assert: (materialized instVarNamed: 'relatedPackagesWatcher') isNil.
	self assert: (materialized instVarNamed: 'approvalInteractor') isNil.
	self assert: (materialized instVarNamed: 'logger') isNil.
	self assert: materialized approvalInteractor topic identicalTo: materialized
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicStatusIsPreservedAfterFuelRoundTrip [

	| topic bytes materialized |
	topic := self newTopic: 'Status round-trip'.
	topic stateMachine handleEvent: #promptSent.
	topic stateMachine handleEvent: #turnEnded.
	self assert: topic status equals: #endTurn.
	bytes := FLSerializer serializeToByteArray: topic.
	materialized := FLMaterializer materializeFromByteArray: bytes.
	self assert: materialized status equals: #endTurn
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicNamedReturnsNilWhenNoMatch [

	| manager |
	manager := AbTopicManager forTest.
	self assert: (manager topicNamed: 'nonexistent') isNil
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicNamedReturnsTopic [

	| manager topic |
	manager := AbTopicManager forTest.
	topic := self newTopic: 'Named topic'.
	topic name: 'my-topic'.
	manager addTopic: topic.
	self assert: (manager topicNamed: 'my-topic') == topic
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicNamedWithDuplicatesReturnsByTopicIdOrder [

	| manager topic1 topic2 result |
	manager := AbTopicManager forTest.
	topic1 := self newTopic: 'First'.
	topic2 := self newTopic: 'Second'.
	topic1 name: 'shared-name'.
	topic2 name: 'shared-name'.
	manager addTopic: topic1.
	manager addTopic: topic2.
	result := manager topicNamed: 'shared-name'.
	self assert: result name equals: 'shared-name'.
	self assert: result topicId equals: ({ topic1. topic2 } asSortedCollection: [ :a :b | a topicId < b topicId ]) first topicId
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicsInitiallyEmpty [

	self assert: AbTopicManager forTest topics isEmpty
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicsNamedReturnsAllMatchingTopics [

	| manager topic1 topic2 topic3 result |
	manager := AbTopicManager forTest.
	topic1 := self newTopic: 'First'.
	topic2 := self newTopic: 'Second'.
	topic3 := self newTopic: 'Third'.
	topic1 name: 'shared-name'.
	topic2 name: 'shared-name'.
	topic3 name: 'other-name'.
	manager addTopic: topic1.
	manager addTopic: topic2.
	manager addTopic: topic3.
	result := manager topicsNamed: 'shared-name'.
	self assert: result size equals: 2.
	self assert: (result includes: topic1).
	self assert: (result includes: topic2).
	self deny: (result includes: topic3)
]

{ #category : 'tests' }
AbTopicManagerTest >> testTopicsNamedReturnsEmptyWhenNoMatch [

	| manager |
	manager := AbTopicManager forTest.
	self assert: (manager topicsNamed: 'nonexistent') isEmpty
]

{ #category : 'tests' }
AbTopicManagerTest >> testClassAnnouncerReturnsAnnouncer [

	self assert: AbTopicManager announcer class equals: Announcer
]

{ #category : 'tests' }
AbTopicManagerTest >> testClassAnnouncerCanBeReplaced [

	| originalAnnouncer privateAnnouncer |
	originalAnnouncer := AbTopicManager announcer.
	privateAnnouncer := Announcer new.
	[
	AbTopicManager announcer: privateAnnouncer.
	self assert: AbTopicManager announcer == privateAnnouncer ]
		ensure: [ AbTopicManager announcer: originalAnnouncer ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testIsMonitoringFalseByDefault [

	self deny: AbTopicManager forTest isMonitoring
]

{ #category : 'tests' }
AbTopicManagerTest >> testStartMonitoringStartsBackgroundProcess [

	| manager |
	manager := AbTopicManager new.
	[
	manager startMonitoring.
	self assert: manager isMonitoring ]
		ensure: [ manager stopMonitoring ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testStopMonitoringTerminatesBackgroundProcess [

	| manager |
	manager := AbTopicManager new.
	manager startMonitoring.
	manager stopMonitoring.
	self deny: manager isMonitoring
]

{ #category : 'tests' }
AbTopicManagerTest >> testResumeStalledTopicsSendsResumePromptOnlyToStalledTopics [

	| manager stalledTopic healthyTopic sentPrompts |
	manager := AbTopicManager forTest.
	sentPrompts := OrderedCollection new.

	stalledTopic := AbMockTopicNoPromptSend new.
	stalledTopic topicGoal description: 'Do the thing'.
	stalledTopic settings goalHavingTopicStallThresholdSeconds: 0.
	stalledTopic onSendBlock: [ :text :res | sentPrompts add: text ].
	stalledTopic stateMachine handleEvent: #promptSent.
	stalledTopic stateMachine handleEvent: #turnEnded.
	stalledTopic addSystemMessage: 'still working'.

	healthyTopic := AbMockTopicNoPromptSend new.
	healthyTopic onSendBlock: [ :text :res | sentPrompts add: text ].

	manager addTopic: stalledTopic.
	manager addTopic: healthyTopic.

	manager resumeStalledTopics.

	self assert: sentPrompts size equals: 1.
	self assert: sentPrompts first equals: stalledTopic topicGoal resumePrompt
]

{ #category : 'tests' }
AbTopicManagerTest >> testStartUpTrueStartsMonitoringAndWatching [

	| topic |
	AbTopicManager default: AbTopicManager new.
	topic := self newTopic: 'Resume topic'.
	AbTopicManager default addTopic: topic.
	AbTopicManager startUp: true.
	self assert: AbTopicManager default isMonitoring.
	self assert: topic relatedPackagesWatcher isWatching
]

{ #category : 'tests' }
AbTopicManagerTest >> testDefaultLoadedStopsPreviousMonitoring [

	| oldManager newManager |
	oldManager := AbTopicManager new.
	oldManager startMonitoring.
	self assert: oldManager isMonitoring.

	newManager := AbTopicManager new.
	AbTopicManager default: oldManager.
	AbTopicManager defaultLoaded: newManager.
	self deny: oldManager isMonitoring.
	self assert: newManager isMonitoring
]

{ #category : 'tests' }
AbTopicManagerTest >> testAbTopicManagerLoadedConstructor [

	| manager announcement |
	manager := AbTopicManager forTest.
	announcement := AbTopicManagerLoaded topicManager: manager.
	self assert: announcement class equals: AbTopicManagerLoaded.
	self assert: announcement topicManager == manager
]

{ #category : 'tests' }
AbTopicManagerTest >> testDefaultLoadedSetsDefaultAndAnnouncesAbTopicManagerLoaded [

	| newManager received |
	newManager := AbTopicManager new.
	"defaultLoaded: tears down the current default, so swap in a throwaway one to keep the original's topics connected."
	AbTopicManager default: AbTopicManager new.
	[
	AbTopicManager announcer when: AbTopicManagerLoaded do: [ :ann | received := ann topicManager ] for: self.
	AbTopicManager defaultLoaded: newManager.
	self assert: AbTopicManager default == newManager.
	self assert: received == newManager ]
		ensure: [ AbTopicManager announcer unsubscribe: self ]
]

{ #category : 'tests' }
AbTopicManagerTest >> testLoadAnnouncesAbTopicManagerLoaded [
	"Use a private announcer: announcing on AbTopicManager announcer would switch open topic lists to newManager."

	| received newManager announcer |
	received := nil.
	newManager := AbTopicManager new.
	announcer := Announcer new.
	announcer
		when: AbTopicManagerLoaded
		do: [ :ann | received := ann topicManager ]
		for: self.
	announcer announce: (AbTopicManagerLoaded topicManager: newManager).
	self assert: received == newManager
]
