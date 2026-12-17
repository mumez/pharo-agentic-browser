Class {
	#name : 'AbEnvironmentVariablesTest',
	#superclass : 'AbTestCase',
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbEnvironmentVariablesTest >> tearDown [

	AbEnvironmentVariables resetDefault.
	super tearDown
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testResetDefaultDiscardsCachedValues [

	AbEnvironmentVariables default uvxPath: '/explicit/uvx'.
	AbEnvironmentVariables resetDefault.
	self deny: AbEnvironmentVariables default uvxPath equals: '/explicit/uvx'
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathAnswersEmptyStringWhenNeitherEnvironmentNorCommandLookupHasIt [

	self assert: AbEnvironmentVariablesStub new uvxPath equals: ''
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathAnswersExplicitValueFirst [

	| variables |
	variables := AbEnvironmentVariablesStub new.
	variables osEnvironment at: 'AB_UVX_PATH' put: '/env/uvx'.
	variables commandPaths at: 'uvx' put: '/which/uvx'.
	variables uvxPath: '/explicit/uvx'.
	self assert: variables uvxPath equals: '/explicit/uvx'
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathCachesResolvedValue [

	| variables |
	variables := AbEnvironmentVariablesStub new.
	variables commandPaths at: 'uvx' put: '/which/uvx'.
	variables uvxPath.
	variables commandPaths at: 'uvx' put: '/changed/uvx'.
	self assert: variables uvxPath equals: '/which/uvx'.
	self assert: variables commandLookupCount equals: 1
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathFallsBackToCommandLookupWhenEnvironmentVariableIsEmpty [

	| variables |
	variables := AbEnvironmentVariablesStub new.
	variables osEnvironment at: 'AB_UVX_PATH' put: ''.
	variables commandPaths at: 'uvx' put: '/which/uvx'.
	self assert: variables uvxPath equals: '/which/uvx'
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathPrefersEnvironmentVariableOverCommandLookup [

	| variables |
	variables := AbEnvironmentVariablesStub new.
	variables osEnvironment at: 'AB_UVX_PATH' put: '/env/uvx'.
	variables commandPaths at: 'uvx' put: '/which/uvx'.
	self assert: variables uvxPath equals: '/env/uvx'.
	self assert: variables commandLookupCount equals: 0
]

{ #category : 'tests' }
AbEnvironmentVariablesTest >> testUvxPathUsesCommandLookupWithoutEnvironmentVariable [

	| variables |
	variables := AbEnvironmentVariablesStub new.
	variables commandPaths at: 'uvx' put: '/which/uvx'.
	self assert: variables uvxPath equals: '/which/uvx'
]
