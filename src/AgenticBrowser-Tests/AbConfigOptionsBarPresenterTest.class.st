Class {
	#name : 'AbConfigOptionsBarPresenterTest',
	#superclass : 'AbTestCase',
	#instVars : [
		'bar'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbConfigOptionsBarPresenterTest >> setUp [

	super setUp.
	bar := AbConfigOptionsBarPresenter new
]

{ #category : 'private' }
AbConfigOptionsBarPresenterTest >> topicWithModel: aModelValue mode: aModeValue [

	| topic |
	topic := self newTopic.
	topic updateConfigOptions: (OrderedCollection
			 with: (self modelOptionWithCurrentValue: aModelValue)
			 with: (self modeOptionWithCurrentValue: aModeValue)).
	^ topic
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testCommandNamesAreShownSorted [

	bar commandNames: #( 'status' 'help' ).
	self assert: bar commandsDropList items asArray equals: #( 'help' 'status' )
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testDropListsDisabledInitially [

	self deny: bar commandsDropList isEnabled.
	self deny: bar modelDropList isEnabled.
	self deny: bar modeDropList isEnabled
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testDropListsUseWidePopup [

	{ bar commandsDropList. bar modelDropList. bar modeDropList } do: [ :dropList |
		self assert: dropList class equals: AbWidePopupDropListPresenter ]
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModeDropListRetainsSelectionWhenDisabled [

	bar syncModeDropListFromTopic: (self topicWithModel: 'claude-sonnet-4-6' mode: 'ask').
	bar updateDropListsEnabled: false.
	self assert: bar selectedModeName equals: 'Ask'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModeDropListShowsPlaceholderWhenTopicHasNoModeOption [

	bar syncModeDropListFromTopic: self newTopic.
	self assert: bar modeNames asArray equals: #( '- mode -' ).
	self assert: bar selectedModeName equals: '- mode -'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModeDropListShowsTopicModesAndSelectsCurrent [

	bar syncModeDropListFromTopic: (self topicWithModel: 'claude-sonnet-4-6' mode: 'code').
	self assert: bar modeNames asArray equals: #( 'Ask' 'Code' ).
	self assert: bar selectedModeName equals: 'Code'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModelDropListRetainsSelectionWhenDisabled [

	bar syncModelDropListFromTopic: (self topicWithModel: 'claude-sonnet-4-6' mode: 'ask').
	bar updateDropListsEnabled: false.
	self assert: bar selectedModelName equals: 'claude-sonnet-4-6'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModelDropListShowsPlaceholderWhenTopicIsNil [

	bar syncModelDropListFromTopic: nil.
	self assert: bar modelNames asArray equals: #( '- model -' ).
	self assert: bar selectedModelName equals: '- model -'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testModelDropListShowsTopicModelsAndSelectsCurrent [

	bar syncModelDropListFromTopic: (self topicWithModel: 'claude-opus-4-7' mode: 'ask').
	self assert: bar modelNames asArray equals: #( 'claude-sonnet-4-6' 'claude-opus-4-7' ).
	self assert: bar selectedModelName equals: 'claude-opus-4-7'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testNamesInitiallyEmpty [

	self assert: bar commandNames isEmpty.
	self assert: bar modelNames isEmpty.
	self assert: bar modeNames isEmpty
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testSelectingCommandNotifiesCommandName [

	| selectedCommand |
	bar onCommandSelectedDo: [ :commandName | selectedCommand := commandName ].
	bar commandNames: #( 'init' ).
	bar commandsDropList selectItem: 'init'.
	self assert: selectedCommand equals: 'init'
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testSelectingModeNotifiesModeConfigIdAndOptionValue [

	| notified |
	bar onConfigOptionSelectedDo: [ :configId :value | notified := { configId. value } ].
	bar syncModeDropListFromTopic: (self topicWithModel: 'claude-sonnet-4-6' mode: 'ask').
	bar modeDropList selectItem: 'Code'.
	self assert: notified equals: #( 'mode' 'code' )
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testSelectingModelNotifiesModelConfigIdAndOptionValue [

	| notified |
	bar onConfigOptionSelectedDo: [ :configId :value | notified := { configId. value } ].
	bar syncModelDropListFromTopic: (self topicWithModel: 'claude-sonnet-4-6' mode: 'ask').
	bar modelDropList selectItem: 'claude-opus-4-7'.
	self assert: notified equals: #( 'model' 'claude-opus-4-7' )
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testSyncingFromTopicDoesNotNotifySelections [

	| notifications topic |
	notifications := OrderedCollection new.
	bar onCommandSelectedDo: [ :commandName | notifications add: commandName ].
	bar onConfigOptionSelectedDo: [ :configId :value | notifications add: configId ].
	topic := self topicWithModel: 'claude-sonnet-4-6' mode: 'ask'.
	bar commandNames: #( 'init' ).
	bar syncModelDropListFromTopic: topic.
	bar syncModeDropListFromTopic: topic.
	self assert: notifications isEmpty
]

{ #category : 'tests' }
AbConfigOptionsBarPresenterTest >> testUpdateDropListsEnabledEnablesAllDropLists [

	bar updateDropListsEnabled: true.
	self assert: bar commandsDropList isEnabled.
	self assert: bar modelDropList isEnabled.
	self assert: bar modeDropList isEnabled
]
