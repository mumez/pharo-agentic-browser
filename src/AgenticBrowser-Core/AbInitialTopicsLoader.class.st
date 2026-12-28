"
I create the initial topics described in ab-init.json, so that a fresh environment starts with topics nobody had to register by hand.

Responsibility:
- I read the initialTopics array of ab-init.json and answer one AbTopic per valid entry. I never write to the file.
- I skip an invalid entry, and ignore an unreadable or malformed file, with a warning on the Transcript, so that a mistake in the file cannot prevent AgenticBrowser from starting.

Collaborators:
- AbTopicManager: It asks me for the topics to register when there is no ab-topics.fuel and it has no topics yet.
- AbTopic: I create and configure an instance for each valid entry.
- AbSettings: I resolve an agentName through its #agentArgumentsPresets.
- AbWorkingDirectory: I ask it for the package prefix patterns found in a workingDir.
- AbLocalLogger: I log my warnings through it.

Public API and Key Messages:
- #load - Answer an Array of new, unregistered AbTopics in file order, read from the default file.
- #loadFrom: - Same as #load, but read the given file.

Internal Representation:
- fileName (class inst var) - File name under the agentic browser root; 'ab-init.json' when nil; reset on class initialize. Tests swap it to load their own file.

Implementation Points:
- Keys of an entry: title (required), agentName (optional; the name of one of the coding agents in AbSettings), workingDir (optional; an existing directory, as an absolute path or a path starting with ~). Unknown keys are ignored.
"
Class {
	#name : 'AbInitialTopicsLoader',
	#superclass : 'Object',
	#classInstVars : [
		'fileName'
	],
	#category : 'AgenticBrowser-Core',
	#package : 'AgenticBrowser-Core'
}

{ #category : 'defaults' }
AbInitialTopicsLoader class >> defaultFileName [

	^ 'ab-init.json'
]

{ #category : 'defaults' }
AbInitialTopicsLoader class >> defaultFileReference [

	^ AbSettings defaultAgenticBrowserRootDirectory / self fileName
]

{ #category : 'accessing' }
AbInitialTopicsLoader class >> fileName [

	^ fileName ifNil: [ self defaultFileName ]
]

{ #category : 'accessing' }
AbInitialTopicsLoader class >> fileName: aString [

	fileName := aString
]

{ #category : 'class initialization' }
AbInitialTopicsLoader class >> initialize [

	fileName := nil
]

{ #category : 'private' }
AbInitialTopicsLoader >> agentArgumentsPresets [

	^ AbSettings default agentArgumentsPresets
]

{ #category : 'private' }
AbInitialTopicsLoader >> createTopicFrom: anEntryDictionary [

	| topic |
	topic := AbTopic new title: (anEntryDictionary at: 'title') trimBoth.
	(anEntryDictionary at: 'agentName' ifAbsent: [ nil ]) ifNotNil: [ :agentName |
		topic agentArguments: (self agentArgumentsPresets at: agentName) ].
	(self hasWorkingDir: anEntryDictionary) ifTrue: [
		| path |
		path := (self workingDirectoryReferenceFor: (anEntryDictionary at: 'workingDir')) fullName.
		topic workingDirectoryPath: path.
		topic packagePrefixes: (AbWorkingDirectory detectPackagePrefixesFromDirectory: path) ].
	^ topic
]

{ #category : 'private' }
AbInitialTopicsLoader >> hasWorkingDir: anEntryDictionary [

	| workingDir |
	workingDir := anEntryDictionary at: 'workingDir' ifAbsent: [ nil ].
	^ workingDir notNil and: [ (workingDir isString and: [ workingDir isAllSeparators ]) not ]
]

{ #category : 'validating' }
AbInitialTopicsLoader >> invalidReasonOf: anEntry [
	"Answer why no topic can be created from anEntry, or nil when it is valid."

	| title |
	anEntry isDictionary ifFalse: [ ^ 'not a JSON object' ].
	title := anEntry at: 'title' ifAbsent: [ nil ].
	(title isString and: [ title trimBoth notEmpty ]) ifFalse: [ ^ 'title is missing' ].
	(anEntry at: 'agentName' ifAbsent: [ nil ]) ifNotNil: [ :agentName |
		(self agentArgumentsPresets includesKey: agentName) ifFalse: [
			^ 'unknown agentName ''{1}''' format: { agentName } ] ].
	^ (self hasWorkingDir: anEntry) ifTrue: [
		  self invalidReasonOfWorkingDir: (anEntry at: 'workingDir') ]
]

{ #category : 'validating' }
AbInitialTopicsLoader >> invalidReasonOfWorkingDir: aWorkingDir [

	| directory |
	aWorkingDir isString ifFalse: [ ^ 'workingDir is not a string' ].
	directory := self workingDirectoryReferenceFor: aWorkingDir.
	directory isAbsolute ifFalse: [ ^ 'workingDir ''{1}'' is not an absolute path' format: { aWorkingDir } ].
	directory isDirectory ifFalse: [ ^ 'workingDir ''{1}'' is not an existing directory' format: { aWorkingDir } ].
	^ nil
]

{ #category : 'loading' }
AbInitialTopicsLoader >> load [

	^ self loadFrom: self class defaultFileReference
]

{ #category : 'loading' }
AbInitialTopicsLoader >> loadFrom: aFileReference [

	| validEntries |
	validEntries := (self readInitialTopicEntriesFrom: aFileReference) select: [ :each |
		                | invalidReason |
		                invalidReason := self invalidReasonOf: each.
		                invalidReason ifNotNil: [
			                self logWarning: ('skipping topic {1}: {2}' format: { each printString. invalidReason }) ].
		                invalidReason isNil ].
	^ validEntries collect: [ :each | self createTopicFrom: each ]
]

{ #category : 'private' }
AbInitialTopicsLoader >> readInitialTopicEntriesFrom: aFileReference [

	| json entries |
	aFileReference exists ifFalse: [ ^ #() ].
	json := [ STONJSON fromString: aFileReference contents ]
		        on: Error
		        do: [ :e |
			        self logWarning: ('cannot read the file: {1}' format: { e messageText }).
			        ^ #() ].
	json isDictionary ifFalse: [
		self logWarning: 'the file does not contain a JSON object'.
		^ #() ].
	entries := json at: 'initialTopics' ifAbsent: [ ^ #() ].
	entries isArray ifFalse: [
		self logWarning: 'initialTopics is not an array'.
		^ #() ].
	^ entries
]

{ #category : 'private' }
AbInitialTopicsLoader >> logWarning: aString [

	self logger warn: ('AbInitialTopicsLoader: {1}' format: { aString })
]

{ #category : 'accessing' }
AbInitialTopicsLoader >> logger [

	^ AbLocalLogger new
]

{ #category : 'private' }
AbInitialTopicsLoader >> workingDirectoryReferenceFor: aPathString [

	| path home |
	path := aPathString trimBoth.
	home := FileLocator home asFileReference.
	path = '~' ifTrue: [ ^ home ].
	(path beginsWith: '~/') ifTrue: [ ^ home / (path allButFirst: 2) ].
	^ path asFileReference
]
