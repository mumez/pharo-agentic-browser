Class {
	#name : 'AbChatStatusBarPresenterTest',
	#superclass : 'AbTestCase',
	#instVars : [
		'statusBar'
	],
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'running' }
AbChatStatusBarPresenterTest >> setUp [

	super setUp.
	statusBar := AbChatStatusBarPresenter new
]

{ #category : 'running' }
AbChatStatusBarPresenterTest >> tearDown [

	statusBar stopDotsAnimation.
	super tearDown
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testClearStatusTextEmptiesStatusLabel [

	statusBar statusText: '..'.
	statusBar clearStatusText.
	self assert: statusBar statusLabel label equals: ''
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testConfigOptionsDropListsAreShownDirectlyInLayout [

	| bar |
	bar := statusBar configOptionsBar.
	self
		assert: (statusBar layout children first: 3)
		equals: { bar commandsDropList. bar modelDropList. bar modeDropList }
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testFileAttachmentButtonRunsRegisteredAction [

	| clicked |
	clicked := false.
	statusBar onFileAttachmentAction: [ clicked := true ].
	statusBar fileAttachmentButton click.
	self assert: clicked
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testNextDotsTextCyclesFromEmpty [

	self assert: (statusBar nextDotsTextAfter: '') equals: '.'
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testNextDotsTextCyclesOneDot [

	self assert: (statusBar nextDotsTextAfter: '.') equals: '..'
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testNextDotsTextCyclesThreeDots [

	self assert: (statusBar nextDotsTextAfter: '...') equals: ''
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testNextDotsTextCyclesTwoDots [

	self assert: (statusBar nextDotsTextAfter: '..') equals: '...'
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testReleaseStopsDotsAnimation [

	statusBar startDotsAnimation.
	statusBar release.
	self assert: statusBar dotsAnimationProcess isNil
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testScreenshotButtonRunsRegisteredAction [

	| clicked |
	clicked := false.
	statusBar onScreenshotAction: [ clicked := true ].
	statusBar screenshotButton click.
	self assert: clicked
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testStartDotsAnimationStartsProcess [

	statusBar startDotsAnimation.
	self assert: statusBar dotsAnimationProcess notNil
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testStatusTextIsShownInStatusLabel [

	statusBar statusText: '...'.
	self assert: statusBar statusLabel label equals: '...'.
	self assert: statusBar statusText equals: '...'
]

{ #category : 'tests' }
AbChatStatusBarPresenterTest >> testStopDotsAnimationStopsProcessAndClearsStatusText [

	statusBar startDotsAnimation.
	statusBar statusText: '..'.
	statusBar stopDotsAnimation.
	self assert: statusBar dotsAnimationProcess isNil.
	self assert: statusBar statusText isEmpty
]
