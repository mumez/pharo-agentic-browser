Class {
	#name : 'AbMcpServersLoader',
	#superclass : 'Object',
	#instVars : [
		'mcpJsonFile',
		'settings'
	],
	#category : 'AgenticBrowser-Core',
	#package : 'AgenticBrowser-Core'
}

{ #category : 'defaults' }
AbMcpServersLoader class >> defaultMcpJsonFileReference [

	^ AbSettings defaultAgenticBrowserRootDirectory / 'mcp.json'
]

{ #category : 'private' }
AbMcpServersLoader >> addSmalltalkInteropMcpTo: aDict [
	| server |
	server := ACPMcpServer new
		name: 'smalltalk-interop';
		command: self uvxCommand;
		args: #( '--from' 'git+https://github.com/mumez/smalltalk-interop-mcp-server.git'
			'smalltalk-interop-mcp-server' );
		yourself.
	"The MCP client reads SIS_PORT. It must match this image's interop port, which SisSettings takes from PHARO_SIS_PORT."
	server addEnvNamed: 'SIS_PORT' value: SisSettings default port asString.
	aDict at: server name put: server asDictionary
]

{ #category : 'private' }
AbMcpServersLoader >> addSmalltalkValidatorMcpTo: aDict [
	| server |
	server := ACPMcpServer new
		name: 'smalltalk-validator';
		command: self uvxCommand;
		args: #( '--from' 'git+https://github.com/mumez/smalltalk-validator-mcp-server.git@main'
			'smalltalk-validator-mcp-server' );
		env: #();
		yourself.
	aDict at: server name put: server asDictionary
]

{ #category : 'private' }
AbMcpServersLoader >> configureServer: aServer fromDict: aConfigDict [

	#( #command #args #type #url ) do: [ :key |
		aConfigDict at: key ifPresent: [ :v |
			aServer perform: key asMutator with: v ] ].
	aConfigDict at: 'env' ifPresent: [ :envSource |
		envSource isDictionary
			ifTrue: [ envSource keysAndValuesDo: [ :k :v | aServer addEnvNamed: k value: v ] ]
			ifFalse: [ aServer env: envSource ] ]
]

{ #category : 'private' }
AbMcpServersLoader >> defaultConfigDicts [

	| dict |
	dict := Dictionary new.
	self addSmalltalkInteropMcpTo: dict.
	self addSmalltalkValidatorMcpTo: dict.
	^ dict
]

{ #category : 'loading' }
AbMcpServersLoader >> load [

	| merged |
	merged := Dictionary new.
	self useDefaultMcpServers ifTrue: [
		merged addAll: self defaultConfigDicts ].
	merged addAll: self loadFromFile.
	^ merged associations
		  collect: [ :assoc | self mcpServerNamed: assoc key fromConfig: assoc value ]
		  as: Array
]

{ #category : 'loading' }
AbMcpServersLoader >> loadFromFile [

	| json |
	(self mcpJsonFile isNil or: [ self mcpJsonFile exists not ]) ifTrue: [ ^ Dictionary new ].
	json := STONJSON fromString: self mcpJsonFile contents.
	^ (json at: 'mcpServers' ifAbsent: [ ^ Dictionary new ]) asDictionary
]

{ #category : 'accessing' }
AbMcpServersLoader >> mcpJsonFile [
	^ mcpJsonFile ifNil: [ mcpJsonFile := self class defaultMcpJsonFileReference ]
]

{ #category : 'accessing' }
AbMcpServersLoader >> mcpJsonFile: aFileReference [
	mcpJsonFile := aFileReference
]

{ #category : 'private' }
AbMcpServersLoader >> mcpServerNamed: aName fromConfig: aConfigDict [
	| server |
	server := ACPMcpServer new.
	server name: aName.
	self configureServer: server fromDict: aConfigDict.
	(server env isNil and: [ server command notNil ]) ifTrue: [ server env: #() ].
	^ server
]

{ #category : 'accessing' }
AbMcpServersLoader >> settings [
	^ settings ifNil: [ settings := AbSettings defaultCopied ]
]

{ #category : 'accessing' }
AbMcpServersLoader >> useDefaultMcpServers [
	^ self settings useDefaultMcpServers
]

{ #category : 'accessing' }
AbMcpServersLoader >> useDefaultMcpServers: aBoolean [
	self settings useDefaultMcpServers: aBoolean
]

{ #category : 'private' }
AbMcpServersLoader >> uvxCommand [
	"ACP stdio transport expects an absolute command path; fall back to the bare name when uvx was not found."

	^ AbEnvironmentVariables default uvxPath ifEmpty: [ 'uvx' ]
]
