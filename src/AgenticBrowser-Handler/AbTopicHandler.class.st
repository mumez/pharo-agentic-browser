"
I bridge ACP client callbacks to an AbTopic, translating protocol objects into domain calls.

Responsibility:
- I implement the ACPClientHandler interface: #sessionUpdate: and #requestPermission:.
- For session updates I dispatch AI message chunks, thought chunks, available-command updates, and config-option updates to the topic's corresponding methods.
- For permission requests I extract the human-readable prompt and option associations from the ACPRequestPermission object, delegate to the topic's approval interactor to obtain a human-approved option id, then build and return the ACP response.

Collaborators:
- AbTopic: I call #addAiTextChunk:, #addAiThoughtChunk:, #updateAvailableCommands:, and #updateConfigOptions: on it.
- AbTopicApprovalInteractor: I call #requestPermission:options: on the topic's interactor.
- ACPClientHandler: My superclass; defines the callback interface expected by ACPClient.
- ACPRequestPermission / ACPRequestPermissionResponse: ACP protocol objects I receive and respond to.
- AbConstants: I fall back to its default allow/deny option symbols when the permission request carries no options.

Public API and Key Messages:
- #topic: - Bind this handler to a specific AbTopic before the session starts.

Internal Representation:
- topic - The AbTopic this handler forwards all callbacks to.
"
Class {
	#name : 'AbTopicHandler',
	#superclass : 'ACPClientHandler',
	#instVars : [
		'topic',
		'logger'
	],
	#category : 'AgenticBrowser-Handler',
	#package : 'AgenticBrowser-Handler'
}

{ #category : 'private' }
AbTopicHandler >> applyApprovalOptionId: anOptionId toResponse: aResponse [

	aResponse selectOptionId: anOptionId asString
]

{ #category : 'accessing' }
AbTopicHandler >> logger [
	^ logger ifNil: [ logger := AbLocalLogger new ]
]

{ #category : 'private' }
AbTopicHandler >> permissionOptionAssociationFor: anACPPermissionOption [
	"Build a label -> kind association for internal approval matching.
	 Using 'kind' (not 'optionId') ensures internal symbols like #allow_once
	 from aiPermissionTimeoutOption always match, even when the ACP optionId
	 differs (e.g. Claude Code sends kind='allow_once', optionId='allow')."

	| label kind |
	label := anACPPermissionOption name.
	kind := anACPPermissionOption kind.
	(label isNil or: [ kind isNil ]) ifTrue: [ ^ nil ].
	^ label asString -> kind asSymbol
]

{ #category : 'private' }
AbTopicHandler >> permissionOptionsFor: anACPRequestPermission [

	| options rawOptions |
	rawOptions := anACPRequestPermission options ifNil: [ #() ].
	options := (rawOptions collect: [ :option |
		            self permissionOptionAssociationFor: option ])
		           reject: [ :assoc | assoc isNil ].
	options ifNotEmpty: [ ^ options asArray ].
	^ {
		  'Allow once' -> AbConstants allowOnce.
		  'Always allow' -> AbConstants allowAlways.
		  'Deny' -> AbConstants rejectOnce }
]

{ #category : 'private' }
AbTopicHandler >> permissionPromptTextFor: anACPRequestPermission [

	| toolCall rawInput title packageName |
	toolCall := anACPRequestPermission toolCall.
	rawInput := self rawInputForToolCall: toolCall.
	title := toolCall ifNil: [ nil ] ifNotNil: [
		         toolCall title
			         ifNotNil: [ :v | v asString ]
			         ifNil: [ (rawInput at: 'title' ifAbsent: [ nil ]) ifNotNil: [ :v | v asString ] ] ].
	packageName := (rawInput at: 'package_name' ifAbsent: [ nil ]) ifNotNil: [ :v | v asString ].
	title ifNil: [ ^ 'AI requested permission' ].
	packageName ifNil: [ ^ 'AI requested permission: ' , title ].
	^ 'AI requested permission: ' , title , ' (' , packageName , ')'
]

{ #category : 'private' }
AbTopicHandler >> rawInputForToolCall: anACPToolCall [

	| toolCallDictionary rawInput |
	anACPToolCall ifNil: [ ^ Dictionary new ].
	toolCallDictionary := anACPToolCall asDictionary.
	rawInput := toolCallDictionary at: 'rawInput' ifAbsent: [ Dictionary new ].
	^ rawInput ifNil: [ Dictionary new ]
]

{ #category : 'agent-callbacks' }
AbTopicHandler >> requestPermission: anACPRequestPermission [

	| response approvalOptionId |
	self logger debug: 'requestPermission: ' , anACPRequestPermission printString.
	approvalOptionId := self topic approvalInteractor
		                  requestPermission: (self permissionPromptTextFor: anACPRequestPermission)
		                  options: (self permissionOptionsFor: anACPRequestPermission).
	self logger debug: 'requestPermission: got approvalOption='
		, approvalOptionId printString.
	response := anACPRequestPermission makeResponse.
	self applyApprovalOptionId:
		(self resolveAcpOptionId: approvalOptionId forRequest: anACPRequestPermission)
		toResponse: response.
	^ response
]

{ #category : 'private' }
AbTopicHandler >> resolveAcpOptionId: aKindSymbol forRequest: anACPRequestPermission [
	"Translate an ACP 'kind' symbol to the actual ACP optionId to send in the response.
	 ACP kind (e.g. #allow_once) is the semantic identifier; optionId is just a unique
	 string chosen by the server (e.g. 'allow'). We match by kind, then return optionId."

	| rawOptions |
	rawOptions := anACPRequestPermission options ifNil: [ ^ aKindSymbol asString ].
	rawOptions do: [ :opt |
		opt kind = aKindSymbol asString ifTrue: [ ^ opt optionId ] ].
	^ aKindSymbol asString
]

{ #category : 'agent-callbacks' }
AbTopicHandler >> sessionUpdate: aSessionUpdate [

	aSessionUpdate isAgentMessageChunk
		ifTrue: [ ^ self topic addAiTextChunk: aSessionUpdate content text ].
	aSessionUpdate isAgentThoughtChunk
		ifTrue: [ ^ self topic addAiThoughtChunk: aSessionUpdate content text ].
	aSessionUpdate isAvailableCommandsUpdate
		ifTrue: [ ^ self topic updateAvailableCommands: aSessionUpdate availableCommands ].
	aSessionUpdate isConfigOptionUpdate
		ifTrue: [ ^ self topic updateConfigOptions: aSessionUpdate configOptions ]
]

{ #category : 'accessing' }
AbTopicHandler >> topic [
	^ topic
]

{ #category : 'accessing' }
AbTopicHandler >> topic: anAbTopic [
	topic := anAbTopic
]
