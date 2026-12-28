Class {
	#name : 'AbNewTopicDialogTest',
	#superclass : 'AbTestCase',
	#category : 'AgenticBrowser-Tests',
	#package : 'AgenticBrowser-Tests'
}

{ #category : 'tests' }
AbNewTopicDialogTest >> testOnOkClickedSetsDetectedPackagePrefixesOnTopic [

	self withTempDirectoryDo: [ :root |
		| dialog |
		(root / 'src' / 'ACP-Core') ensureCreateDirectory.
		dialog := AbNewTopicDialog new.
		dialog titleField text: 'With prefixes'.
		dialog agentDropList selectIndex: 1.
		dialog workingDirField text: root fullName.
		dialog onOkClicked.
		self assert: dialog topic workingDirectoryPath equals: root fullName.
		self assert: dialog topic packagePrefixes asArray equals: #( 'ACP-*' ) ]
]
