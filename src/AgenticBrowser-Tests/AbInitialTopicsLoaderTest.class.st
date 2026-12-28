Class {
	#name : 'AbInitialTopicsLoaderTest',
	#superclass : 'AbTestCase',
	#instVars : [
		'originalSettings'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'accessing' }
AbInitialTopicsLoaderTest >> originalSettings [

	^ originalSettings
]

{ #category : 'accessing' }
AbInitialTopicsLoaderTest >> originalSettings: anAbSettings [

	originalSettings := anAbSettings
]

{ #category : 'running' }
AbInitialTopicsLoaderTest >> setUp [

	super setUp.
	"Use the code defaults, so the coding agents configured in the image cannot change the results."
	self originalSettings: AbSettings default.
	AbSettings default: AbSettings new
]

{ #category : 'running' }
AbInitialTopicsLoaderTest >> tearDown [

	AbSettings default: self originalSettings.
	super tearDown
]

{ #category : 'private' }
AbInitialTopicsLoaderTest >> loadTopicsFromInitialTopics: anArray [

	^ self loadTopicsFromJson: (STONJSON toString: (Dictionary new
			   at: 'initialTopics' put: anArray;
			   yourself))
]

{ #category : 'private' }
AbInitialTopicsLoaderTest >> loadTopicsFromJson: aString [

	| file |
	file := FileSystem memory root / 'ab-init.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ AbInitialTopicsLoader new loadFrom: file
]

{ #category : 'private' }
AbInitialTopicsLoaderTest >> newInitialTopicTitled: aString [

	^ Dictionary new
		  at: 'title' put: aString;
		  yourself
]

{ #category : 'asserting' }
AbInitialTopicsLoaderTest >> assertOnlyValidTopicIsLoadedWith: anInvalidInitialTopic [

	| topics |
	topics := self loadTopicsFromInitialTopics: {
			          anInvalidInitialTopic.
			          (self newInitialTopicTitled: 'Valid') }.
	self assert: (topics collect: [ :each | each title ]) equals: #( 'Valid' )
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testDefaultFileReferenceIsInAgenticBrowserDirectory [

	self
		assert: AbInitialTopicsLoader defaultFileReference
		equals: AbSettings defaultAgenticBrowserRootDirectory / 'ab-init.json'
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testInitializeResetsFileName [

	AbInitialTopicsLoader fileName: 'ab-test-init.json'.
	AbInitialTopicsLoader initialize.
	self assert: AbInitialTopicsLoader fileName equals: AbInitialTopicsLoader defaultFileName
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadCreatesTopicsInFileOrder [

	| topics |
	topics := self loadTopicsFromInitialTopics: {
			          (self newInitialTopicTitled: 'First').
			          (self newInitialTopicTitled: 'Second') }.
	self assert: (topics collect: [ :each | each title ]) equals: #( 'First' 'Second' )
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadResolvesAgentNameToAgentArguments [

	| topics |
	topics := self loadTopicsFromInitialTopics: {
			          ((self newInitialTopicTitled: 'With agent')
				           at: 'agentName' put: 'OpenCode';
				           yourself) }.
	self assert: topics first agentArguments equals: #( 'opencode' 'acp' )
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadUsesTopicDefaultsWhenOptionalKeysAreMissing [

	| topic |
	topic := (self loadTopicsFromInitialTopics: { (self newInitialTopicTitled: 'Minimal') }) first.
	self assert: topic agentArguments equals: AbTopic new agentArguments.
	self assert: topic workingDirectoryPath equals: topic workingDirectory defaultPath.
	self assert: topic packagePrefixes isEmpty
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadUsesDefaultWorkingDirectoryWhenWorkingDirIsBlank [

	| topic |
	topic := (self loadTopicsFromInitialTopics: {
			           ((self newInitialTopicTitled: 'Blank dir')
				            at: 'workingDir' put: ' ';
				            yourself) }) first.
	self assert: topic workingDirectoryPath equals: topic workingDirectory defaultPath
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSetsWorkingDirectoryAndDetectedPackagePrefixes [

	self withTempDirectoryDo: [ :root |
		| topic |
		(root / 'src' / 'ACP-Core') ensureCreateDirectory.
		topic := (self loadTopicsFromInitialTopics: {
				           ((self newInitialTopicTitled: 'With dir')
					            at: 'workingDir' put: root fullName;
					            yourself) }) first.
		self assert: topic workingDirectoryPath equals: root fullName.
		self assert: topic packagePrefixes asArray equals: #( 'ACP-*' ) ]
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadExpandsTildeToHomeDirectory [

	| topic |
	topic := (self loadTopicsFromInitialTopics: {
			           ((self newInitialTopicTitled: 'Home')
				            at: 'workingDir' put: '~';
				            yourself) }) first.
	self assert: topic workingDirectoryPath equals: FileLocator home fullName
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testWorkingDirectoryReferenceForExpandsTildeSlashPrefix [

	self
		assert: (AbInitialTopicsLoader new workingDirectoryReferenceFor: '~/git/my-project')
		equals: FileLocator home asFileReference / 'git' / 'my-project'
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithoutTitle [

	self assertOnlyValidTopicIsLoadedWith: Dictionary new
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithBlankTitle [

	self assertOnlyValidTopicIsLoadedWith: (self newInitialTopicTitled: ' ')
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithUnknownAgentName [

	self assertOnlyValidTopicIsLoadedWith: ((self newInitialTopicTitled: 'Unknown agent')
			 at: 'agentName' put: 'no-such-agent';
			 yourself)
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithRelativeWorkingDir [

	"'.' exists, so only the check for a relative path can reject it."
	self assertOnlyValidTopicIsLoadedWith: ((self newInitialTopicTitled: 'Relative dir')
			 at: 'workingDir' put: '.';
			 yourself)
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithMissingWorkingDir [

	self withTempDirectoryDo: [ :root |
		self assertOnlyValidTopicIsLoadedWith: ((self newInitialTopicTitled: 'Missing dir')
				 at: 'workingDir' put: (root / 'missing') fullName;
				 yourself) ]
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithNonStringTitle [

	self assertOnlyValidTopicIsLoadedWith: (self newInitialTopicTitled: 42)
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithNonStringAgentName [

	self assertOnlyValidTopicIsLoadedWith: ((self newInitialTopicTitled: 'Non-string agent')
			 at: 'agentName' put: 42;
			 yourself)
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsTopicWithNonStringWorkingDir [

	self assertOnlyValidTopicIsLoadedWith: ((self newInitialTopicTitled: 'Non-string dir')
			 at: 'workingDir' put: 42;
			 yourself)
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadSkipsInitialTopicThatIsNotAnObject [

	self assertOnlyValidTopicIsLoadedWith: 'just a string'
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadIgnoresUnknownKeys [

	| topics |
	topics := self loadTopicsFromJson: '{"other": 1, "initialTopics": [{"title": "Known", "extra": true}]}'.
	self assert: topics size equals: 1
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadAnswersEmptyWhenFileIsMissing [

	self assert: (AbInitialTopicsLoader new loadFrom: FileSystem memory root / 'missing.json') isEmpty
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadAnswersEmptyWhenInitialTopicsKeyIsMissing [

	self assert: (self loadTopicsFromJson: '{}') isEmpty
]

{ #category : 'tests' }
AbInitialTopicsLoaderTest >> testLoadAnswersEmptyForInvalidFileContents [

	#( '' '{"initialTopics": [' '["not an object"]' '{"initialTopics": "not an array"}' '{"initialTopics": {"title": "x"}}' )
		do: [ :each | self assert: (self loadTopicsFromJson: each) isEmpty ]
]
