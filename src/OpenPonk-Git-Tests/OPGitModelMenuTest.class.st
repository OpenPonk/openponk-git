"
Verifies that Commander 1 Git model commands (GitHub/GitLab push and fetch) are properly activated and populated in the toolbar menu across all notations.
"
Class {
	#name : 'OPGitModelMenuTest',
	#superclass : 'TestCase',
	#instVars : [
		'toolbarPresenter',
		'mockWorkbench',
		'projectController'
	],
	#category : 'OpenPonk-Git-Tests-Commands',
	#package : 'OpenPonk-Git-Tests',
	#tag : 'Commands'
}

{ #category : 'running' }
OPGitModelMenuTest >> setUp [

	super setUp.
	projectController := OPProjectController forProject: OPProject new.
	mockWorkbench := Mock new.
	mockWorkbench stub projectController willReturn: projectController.
	mockWorkbench stub workbench willReturn: mockWorkbench.
	mockWorkbench stub announcer willReturn: Announcer new.
	toolbarPresenter := OPWorkbenchToolbar newApplication: SpApplication defaultApplication.
	toolbarPresenter owner: mockWorkbench
]

{ #category : 'running' }
OPGitModelMenuTest >> tearDown [
	toolbarPresenter := nil.
	mockWorkbench := nil.
	projectController := nil.
	super tearDown
]

{ #category : 'tests' }
OPGitModelMenuTest >> testCommandMenuActivationsMetadata [

	| expectedActivations |
	expectedActivations := {
		                       (OPGitUploadToGitHubCommand -> 10).
		                       (OPGitDownloadFromGitHubCommand -> 20).
		                       (OPGitUploadToGitLabCommand -> 30).
		                       (OPGitDownloadFromGitLabCommand -> 40) }.
	expectedActivations do: [ :each |
			| activation |
			activation := each key modelMenuActivation.
			self assert: activation class equals: OPModelMenuActivation.
			self assert: activation menuGroup equals: OPGitMenuGroup.
			self assert: activation menuItemOrder equals: each value ]
]

{ #category : 'tests' }
OPGitModelMenuTest >> testExecuteCommandsOpenExpectedGitForms [

	| testEditor testWindowsBefore cases |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.
	testEditor openEmptyModel: OPTestContainerModel new.

	cases := {
		         {
			         OPGitUploadToGitHubCommand.
			         OPGitCommitUI.
			         OPGitHub }.
		         {
			         OPGitDownloadFromGitHubCommand.
			         OPGitFetchUI.
			         OPGitHub }.
		         {
			         OPGitUploadToGitLabCommand.
			         OPGitCommitUI.
			         OPGitLab }.
		         {
			         OPGitDownloadFromGitLabCommand.
			         OPGitFetchUI.
			         OPGitLab } }.

	testWindowsBefore := (self currentWorld submorphs select: [ :m | m isSystemWindow ]) asIdentitySet.
	[
		cases do: [ :eachCase |
				| command openedWindows presenter |
				command := eachCase first new.
				command readParametersFromContext: testEditor.
				command prepareFullExecutionInContext: testEditor.
				command execute.

				openedWindows := self currentWorld submorphs select: [ :m | m isSystemWindow and: [ (testWindowsBefore includes: m) not ] ].
				self assert: openedWindows size equals: 1.
				presenter := openedWindows first model presenter.
				self assert: presenter class equals: eachCase second.
				self assert: presenter model class equals: eachCase third.
				openedWindows first close ] ] ensure: [
			self currentWorld submorphs
				select: [ :m | m isSystemWindow and: [ (testWindowsBefore includes: m) not ] ]
				thenDo: [ :w | w close ] ]
]

{ #category : 'tests' }
OPGitModelMenuTest >> testGitSubMenuContainsAllGitCommandsWhenEditorHasDiagramController [
	"Verifies that Git model repository submenu contains all 4 git items when active editor has an initialized diagram controller."

	| testEditor modelMenuItem gitItems gitItemNames |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.
	testEditor openEmptyModel: OPTestContainerModel new.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].
	gitItems := modelMenuItem subMenu menuGroups flatCollect: [ :eachGroup |
		            eachGroup menuItems select: [ :eachItem | eachItem name = 'Git model repository' ] ].
	self denyEmpty: gitItems.
	gitItemNames := gitItems first subMenu menuGroups flatCollect: [ :eachGroup |
		                eachGroup menuItems collect: [ :eachItem | eachItem name ] ].
	self
		assertCollection: gitItemNames
		includesAll:
		#( 'Upload project to GitHub' 'Download project from GitHub' 'Upload project to GitLab.com' 'Download project from GitLab.com' )
]

{ #category : 'tests' }
OPGitModelMenuTest >> testGitSubMenuIsAbsentWhenEditorHasNoDiagramController [
	"Verifies that Git model repository submenu is omitted when active editor has no diagram controller."

	| testEditor modelMenuItem gitItems |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].
	gitItems := modelMenuItem subMenu menuGroups flatCollect: [ :eachGroup |
		            eachGroup menuItems select: [ :eachItem | eachItem name = 'Git model repository' ] ].
	self assertEmpty: gitItems
]
