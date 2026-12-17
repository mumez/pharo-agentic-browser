"
I resolve values AgenticBrowser takes from the OS environment and cache them for the running image.

Responsibility:
- I answer #uvxPath, the absolute path of the uvx command: an explicitly set value, else the AB_UVX_PATH environment variable, else the output of `which uvx`, else an empty string.
- I cache each resolved value, so the environment is read and `which` runs only once per default instance.
- I discard my default instance on image startup (class>>startUp:), so values are resolved again after a restart.

Collaborators:
- AbMcpServersLoader: It reads #uvxPath from my default instance for the built-in MCP servers' command.
- OSEnvironment: I read environment variables from it.
- OSSUnixSubprocess: I run `which` with it to find a command on PATH.

Public API and Key Messages:
- class>>#default - The cached instance for this image session.
- class>>#resetDefault - Discard the default instance and its cached values.
- #uvxPath / #uvxPath: - The resolved uvx path, or an explicitly set one that lasts while the image runs.

Implementation Points:
- An environment variable set to an empty string counts as unset.
- The resolved paths are not validated; the agent receiving them reports an invalid path.
"
Class {
	#name : 'AbEnvironmentVariables',
	#superclass : 'Object',
	#instVars : [
		'cachedValues'
	],
	#classInstVars : [
		'default'
	],
	#category : 'AgenticBrowser-Core',
	#package : 'AgenticBrowser-Core'
}

{ #category : 'instance creation' }
AbEnvironmentVariables class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'class initialization' }
AbEnvironmentVariables class >> initialize [

	self resetDefault.
	Smalltalk addToStartUpList: self
]

{ #category : 'class initialization' }
AbEnvironmentVariables class >> resetDefault [

	default := nil
]

{ #category : 'system startup' }
AbEnvironmentVariables class >> startUp: resuming [
	"Drop values cached in a saved image, so they are resolved again from this session's environment."

	resuming ifTrue: [ self resetDefault ]
]

{ #category : 'accessing' }
AbEnvironmentVariables >> cachedValues [

	^ cachedValues ifNil: [ cachedValues := Dictionary new ]
]

{ #category : 'private' }
AbEnvironmentVariables >> environmentAt: aName ifAbsent: aBlock [

	^ (self osEnvironment at: aName ifAbsent: [ '' ]) ifEmpty: aBlock
]

{ #category : 'accessing' }
AbEnvironmentVariables >> osEnvironment [

	^ OSEnvironment current
]

{ #category : 'private' }
AbEnvironmentVariables >> pathOfCommand: aCommandName [
	"Answer the absolute path `which` finds for aCommandName, or an empty string when it finds none."

	OSSUnixSubprocess new
		command: 'which';
		arguments: { aCommandName };
		redirectStdout;
		runAndWaitOnExitDo: [ :process :stdout :stderr |
			^ (stdout ifNil: [ '' ]) trimBoth ]
]

{ #category : 'accessing' }
AbEnvironmentVariables >> uvxPath [

	^ self cachedValues at: #uvxPath ifAbsentPut: [
		  self environmentAt: 'AB_UVX_PATH' ifAbsent: [ self pathOfCommand: 'uvx' ] ]
]

{ #category : 'accessing' }
AbEnvironmentVariables >> uvxPath: aString [

	self cachedValues at: #uvxPath put: aString
]
