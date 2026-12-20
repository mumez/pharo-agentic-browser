"
I am the row of drop-lists in the chat status bar: slash commands, model and mode.

Responsibility:
- I show the topic's available commands (sorted), its model options and its mode options, with a placeholder ('- model -' / '- mode -') when the topic offers none.
- I keep the drop-lists' items in step with a topic's config options without reporting those programmatic changes as user selections.
- I report user selections through callbacks: a command name, or a config id with the selected option's value.
- My drop-lists start disabled; my owner enables them while the topic is idle.
- I have no layout of my own (no #defaultLayout), so do not open me or ask me for #layout / #presenters; that raises ""You must define a layout"". Use me only through #addDropListsTo:, which puts my drop-lists in the owner's row (a nested box layout renders invisible in a height-constrained row on Pharo 14).

Collaborators:
- AbChatStatusBarPresenter: It places my drop-lists in the status bar row via #addDropListsTo:.
- AbChatPresenter: It registers my callbacks, feeds me command names and asks me to sync with its AbTopic.
- AbTopic: I read #modelConfigOption and #modeConfigOption from it.
- AbWidePopupDropListPresenter: My three drop-lists.

Public API and Key Messages:
- #onCommandSelectedDo: - aBlock receives the selected command name.
- #onConfigOptionSelectedDo: - aBlock receives the config id and the selected option value.
- #commandNames: - Replace the command items.
- #syncModelDropListFromTopic: / #syncModeDropListFromTopic: - Show the topic's model / mode options.
- #updateDropListsEnabled: - Enable or disable all three drop-lists.
- #addDropListsTo: - Place my drop-lists in the owner's box layout (I have no layout of my own).

Internal Representation:
- modelConfigId / modeConfigId - The config key strings reported with a selection.
- modelOptions / modeOptions - Cached ACPConfigSelectOption arrays for current model/mode.
- isRefreshingDropdownItems - Guard preventing spurious selection callbacks during programmatic drop-list updates.
"
Class {
	#name : 'AbConfigOptionsBarPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'commandsDropList',
		'modelDropList',
		'modeDropList',
		'isRefreshingDropdownItems',
		'modelConfigId',
		'modelOptions',
		'modeConfigId',
		'modeOptions'
	],
	#category : 'AgenticBrowser-UI',
	#package : 'AgenticBrowser-UI'
}

{ #category : 'layout' }
AbConfigOptionsBarPresenter >> addDropListsTo: aBoxLayout [
	"Add my drop-lists straight into the owner's row. In Pharo 14 a box layout nested in a
	height-constrained row renders its widgets outside the row, so I have no layout of my own."

	aBoxLayout
		add: self commandsDropList withConstraints: [ :c | c width: 120 ];
		add: self modelDropList withConstraints: [ :c | c width: 220 ];
		add: self modeDropList withConstraints: [ :c | c width: 120 ]
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> applyModelCurrentValue: aString [

	aString ifNil: [ ^ self syncModelDropListEmpty ].
	self modelDropList items: { aString }.
	self modelDropList selectIndex: 1
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> applyModelOption: aModelOption [

	| flatOptions |
	flatOptions := self flattenedOptionsFrom: aModelOption options.
	flatOptions
		ifEmpty: [ self applyModelCurrentValue: aModelOption currentValue ]
		ifNotEmpty: [
		self applyModelOptions: flatOptions currentValue: aModelOption currentValue ]
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> applyModelOptions: flatOptions currentValue: aString [

	| selectedModel |
	self modelOptions: flatOptions.
	self modelDropList items: (self modelOptions collect: [ :option | option name ]).
	selectedModel := self modelOptions
		                 detect: [ :option | option value = aString ]
		                 ifNone: [ nil ].
	selectedModel
		ifNil: [ self modelDropList startWithoutSelection ]
		ifNotNil: [ self modelDropList selectItem: selectedModel name ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> commandNames [

	^ self commandsDropList items
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> commandNames: aCollection [

	self refreshDropdownItems: [
		self commandsDropList items: aCollection asSortedCollection asArray ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> commandsDropList [

	^ commandsDropList
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> flattenedOptionsFrom: aCollection [

	| result |
	result := OrderedCollection new.
	aCollection do: [ :item |
		(item isKindOf: ACPConfigSelectGroup)
			ifTrue: [ result addAllLast: item options ]
			ifFalse: [ result add: item ] ].
	^ result asArray
]

{ #category : 'initialization' }
AbConfigOptionsBarPresenter >> initializePresenters [

	super initializePresenters.
	commandsDropList := self instantiate: AbWidePopupDropListPresenter.
	modelDropList := self instantiate: AbWidePopupDropListPresenter.
	modeDropList := self instantiate: AbWidePopupDropListPresenter.
	{ commandsDropList. modelDropList. modeDropList } do: [ :dropList |
		dropList startWithoutSelection ].
	self updateDropListsEnabled: false
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> isRefreshingDropdownItems [

	^ isRefreshingDropdownItems ifNil: [ false ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeConfigId [

	^ modeConfigId ifNil: [ 'mode' ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeConfigId: aString [

	modeConfigId := aString
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeDropList [

	^ modeDropList
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeNames [

	^ self modeDropList items
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> modeOptionValueNamed: aModeName [

	^ (self modeOptions
		   detect: [ :option | option name = aModeName ]
		   ifNone: [ nil ]) ifNotNil: [ :option | option value ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeOptions [

	^ modeOptions ifNil: [ #() ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modeOptions: aCollection [

	modeOptions := (aCollection ifNil: [ #() ]) asArray
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelConfigId [

	^ modelConfigId ifNil: [ 'model' ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelConfigId: aString [

	modelConfigId := aString
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelDropList [

	^ modelDropList
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelNames [

	^ self modelDropList items
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> modelOptionValueNamed: aModelName [
	"Without cached options the drop-list shows the raw current value, so the name is the value."

	self modelOptions ifEmpty: [ ^ aModelName ].
	^ (self modelOptions
		   detect: [ :option | option name = aModelName ]
		   ifNone: [ nil ]) ifNotNil: [ :option | option value ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelOptions [

	^ modelOptions ifNil: [ #() ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> modelOptions: aCollection [

	modelOptions := (aCollection ifNil: [ #() ]) asArray
]

{ #category : 'events' }
AbConfigOptionsBarPresenter >> onCommandSelectedDo: aBlock [

	self whenUserSelectsItemOf: self commandsDropList do: aBlock
]

{ #category : 'events' }
AbConfigOptionsBarPresenter >> onConfigOptionSelectedDo: aBlock [
	"aBlock receives the config id and the value of the option the user selected."

	self whenUserSelectsItemOf: self modelDropList do: [ :modelName |
		(self modelOptionValueNamed: modelName) ifNotNil: [ :value |
			aBlock value: self modelConfigId value: value ] ].
	self whenUserSelectsItemOf: self modeDropList do: [ :modeName |
		(self modeOptionValueNamed: modeName) ifNotNil: [ :value |
			aBlock value: self modeConfigId value: value ] ]
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> refreshDropdownItems: aBlock [

	[ isRefreshingDropdownItems := true.
	aBlock value ] ensure: [ isRefreshingDropdownItems := false ]
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> selectedModeName [

	^ self modeDropList selectedItem
]

{ #category : 'accessing' }
AbConfigOptionsBarPresenter >> selectedModelName [

	^ self modelDropList selectedItem
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> syncModeDropListEmpty [

	self refreshDropdownItems: [
		self modeDropList items: #('- mode -').
		self modeDropList selectIndex: 1 ]
]

{ #category : 'syncing' }
AbConfigOptionsBarPresenter >> syncModeDropListFromTopic: aTopic [

	| modeOption selectedMode |
	modeOption := aTopic ifNotNil: [ :t | t modeConfigOption ].
	modeOption ifNil: [ ^ self syncModeDropListEmpty ].
	self refreshDropdownItems: [
		self modeConfigId: modeOption id.
		self modeOptions: modeOption options.
		self modeDropList items: (self modeOptions collect: [ :option | option name ]).
		selectedMode := self modeOptions
			                detect: [ :option | option value = modeOption currentValue ]
			                ifNone: [ nil ].
		selectedMode
			ifNil: [ self modeDropList startWithoutSelection ]
			ifNotNil: [ self modeDropList selectItem: selectedMode name ] ]
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> syncModelDropListEmpty [

	self refreshDropdownItems: [
		self modelDropList items: #('- model -').
		self modelDropList selectIndex: 1 ]
]

{ #category : 'syncing' }
AbConfigOptionsBarPresenter >> syncModelDropListFromTopic: aTopic [

	| modelOption |
	modelOption := aTopic ifNotNil: [ :t | t modelConfigOption ].
	modelOption ifNil: [ ^ self syncModelDropListEmpty ].
	self refreshDropdownItems: [
		self modelConfigId: modelOption id.
		self applyModelOption: modelOption ]
]

{ #category : 'actions' }
AbConfigOptionsBarPresenter >> updateDropListsEnabled: aBoolean [

	self commandsDropList enabled: aBoolean.
	self modelDropList enabled: aBoolean.
	self modeDropList enabled: aBoolean
]

{ #category : 'private' }
AbConfigOptionsBarPresenter >> whenUserSelectsItemOf: aDropList do: aBlock [

	aDropList whenSelectedItemChangedDo: [ :item |
		(item notNil and: [ self isRefreshingDropdownItems not ]) ifTrue: [
			aBlock value: item ] ]
]
