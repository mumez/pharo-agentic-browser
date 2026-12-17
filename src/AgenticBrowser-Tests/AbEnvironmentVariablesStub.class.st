"
I am an AbEnvironmentVariables whose OS environment and command lookup are fixed by the test, so tests do not depend on the machine running them.

Responsibility:
- I answer environment variables from my own Dictionary instead of OSEnvironment.
- I answer command paths from my own Dictionary ('' when unknown) instead of running `which`, and count the lookups.

Collaborators:
- AbEnvironmentVariablesTest: It configures me and checks how values are resolved and cached.
"
Class {
	#name : 'AbEnvironmentVariablesStub',
	#superclass : 'AbEnvironmentVariables',
	#instVars : [
		'osEnvironment',
		'commandPaths',
		'commandLookupCount'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'accessing' }
AbEnvironmentVariablesStub >> commandLookupCount [

	^ commandLookupCount ifNil: [ commandLookupCount := 0 ]
]

{ #category : 'accessing' }
AbEnvironmentVariablesStub >> commandLookupCount: anInteger [

	commandLookupCount := anInteger
]

{ #category : 'accessing' }
AbEnvironmentVariablesStub >> commandPaths [

	^ commandPaths ifNil: [ commandPaths := Dictionary new ]
]

{ #category : 'accessing' }
AbEnvironmentVariablesStub >> osEnvironment [

	^ osEnvironment ifNil: [ osEnvironment := Dictionary new ]
]

{ #category : 'private' }
AbEnvironmentVariablesStub >> pathOfCommand: aCommandName [

	self commandLookupCount: self commandLookupCount + 1.
	^ self commandPaths at: aCommandName ifAbsent: [ '' ]
]
