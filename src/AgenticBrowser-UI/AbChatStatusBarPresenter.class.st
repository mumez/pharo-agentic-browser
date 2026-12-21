"
I am the status bar row at the bottom of the chat pane.

Responsibility:
- I lay out, left to right: the config options drop-lists, the screenshot capture button, the file attachment button, and a status label at the right end.
- I animate the status label with cycling dots ('.', '..', '...') while the topic is working.
- I report button clicks through actions registered by my owner.

Collaborators:
- AbChatPresenter: It registers my button actions and starts/stops the dots animation from the topic status.
- AbConfigOptionsBarPresenter: My drop-list row; AbChatPresenter talks to it through #configOptionsBar.
- AbUiConstants: Supplies my button icons.

Public API and Key Messages:
- #configOptionsBar - The drop-list row.
- #onScreenshotAction: / #onFileAttachmentAction: - Register button actions.
- #startDotsAnimation / #stopDotsAnimation - Start or stop the animated status label; stopping clears it. #release also stops it.
- #statusText: / #clearStatusText - Update the status label.

Internal Representation:
- dotsAnimationProcess - Background process cycling the dots; nil when stopped.
"
Class {
	#name : 'AbChatStatusBarPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'configOptionsBar',
		'screenshotButton',
		'fileAttachmentButton',
		'statusLabel',
		'dotsAnimationProcess'
	],
	#category : 'AgenticBrowser-UI',
	#package : 'AgenticBrowser-UI'
}

{ #category : 'accessing' }
AbChatStatusBarPresenter >> clearStatusText [

	self statusText: ''
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> configOptionsBar [

	^ configOptionsBar
]

{ #category : 'layout' }
AbChatStatusBarPresenter >> defaultLayout [

	| layout |
	layout := SpBoxLayout newLeftToRight
		          borderWidth: 2;
		          vAlignCenter;
		          yourself.
	self configOptionsBar addDropListsTo: layout.
	^ layout
		  add: self screenshotButton withConstraints: [ :c | c width: 28 ];
		  add: self fileAttachmentButton withConstraints: [ :c | c width: 28 ];
		  add: self newNullPresenter;
		  addLast: self statusLabel expand: false;
		  yourself
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> dotsAnimationProcess [

	^ dotsAnimationProcess
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> dotsAnimationProcess: aProcess [

	dotsAnimationProcess := aProcess
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> fileAttachmentButton [

	^ fileAttachmentButton
]

{ #category : 'initialization' }
AbChatStatusBarPresenter >> initializePresenters [

	super initializePresenters.
	configOptionsBar := self instantiate: AbConfigOptionsBarPresenter.
	screenshotButton := self newButton
		                    icon: AbUiConstants boxSelection;
		                    yourself.
	fileAttachmentButton := self newButton
		                        icon: AbUiConstants fileAttachment;
		                        yourself.
	statusLabel := self newLabel
]

{ #category : 'private' }
AbChatStatusBarPresenter >> nextDotsTextAfter: aString [

	aString = '' ifTrue: [ ^ '.' ].
	aString = '.' ifTrue: [ ^ '..' ].
	aString = '..' ifTrue: [ ^ '...' ].
	^ ''
]

{ #category : 'events' }
AbChatStatusBarPresenter >> onFileAttachmentAction: aBlock [

	self fileAttachmentButton action: aBlock
]

{ #category : 'events' }
AbChatStatusBarPresenter >> onScreenshotAction: aBlock [

	self screenshotButton action: aBlock
]

{ #category : 'initialization' }
AbChatStatusBarPresenter >> release [

	self stopDotsAnimation.
	super release
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> screenshotButton [

	^ screenshotButton
]

{ #category : 'actions' }
AbChatStatusBarPresenter >> startDotsAnimation [

	| process |
	self stopDotsAnimation.
	process := [
		| dots |
		dots := ''.
		[ self dotsAnimationProcess notNil ] whileTrue: [
			dots := self nextDotsTextAfter: dots.
			self defer: [ self statusText: dots ].
			500 milliSeconds wait ] ] newProcess.
	process priority: Processor userBackgroundPriority.
	process resume.
	self dotsAnimationProcess: process
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> statusLabel [

	^ statusLabel
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> statusText [

	^ self statusLabel label
]

{ #category : 'accessing' }
AbChatStatusBarPresenter >> statusText: aString [

	self statusLabel label: aString
]

{ #category : 'actions' }
AbChatStatusBarPresenter >> stopDotsAnimation [

	self dotsAnimationProcess: nil.
	self clearStatusText
]
