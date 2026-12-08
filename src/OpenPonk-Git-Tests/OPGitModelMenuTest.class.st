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

{ #category : 'helpers' }
OPGitModelMenuTest >> assertMenuItemsNamed: aNameCollection in: menuItems haveLuminanceSatisfying: aBlock description: aString [

	aNameCollection do: [ :itemName |
			| menuItem |
			menuItem := menuItems detect: [ :each | each name = itemName ].
			self assert: menuItem icon isForm description: 'Git menu icon must resolve to a Form'.
			self assert: (aBlock value: (self averageOpaqueLuminanceOf: menuItem icon)) description: aString ]
]

{ #category : 'helpers' }
OPGitModelMenuTest >> averageOpaqueLuminanceOf: aForm [

	| form32 bits opaqueCount luminanceSum |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	bits := form32 bits.
	opaqueCount := 0.
	luminanceSum := 0.0.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 16 ifTrue: [
					| red green blue |
					red := ((pixel bitShift: -16) bitAnd: 255) / 255.0.
					green := ((pixel bitShift: -8) bitAnd: 255) / 255.0.
					blue := (pixel bitAnd: 255) / 255.0.
					opaqueCount := opaqueCount + 1.
					luminanceSum := luminanceSum + (Color r: red g: green b: blue) luminance ] ].
	opaqueCount = 0 ifTrue: [ ^ 0.0 ].
	^ luminanceSum / opaqueCount
]

{ #category : 'helpers' }
OPGitModelMenuTest >> gitMenuItemsFromToolbar [

	| modelMenuItem gitGroupItem |
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].
	gitGroupItem := (modelMenuItem subMenu menuGroups flatCollect: #menuItems) detect: [ :eachItem |
		                eachItem name = 'Git model repository' ].
	^ gitGroupItem subMenu menuGroups flatCollect: #menuItems
]

{ #category : 'running' }
OPGitModelMenuTest >> setUp [

	| application |
	super setUp.
	application := OPApplication new.
	projectController := OPProjectController forProject: OPProject new.
	mockWorkbench := Mock new.
	mockWorkbench stub projectController willReturn: projectController.
	mockWorkbench stub workbench willReturn: mockWorkbench.
	mockWorkbench stub announcer willReturn: Announcer new.
	mockWorkbench stub application willReturn: application.
	toolbarPresenter := OPWorkbenchToolbar newApplication: application.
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
OPGitModelMenuTest >> testGitMenuIconsAdaptToDarkThemeThroughApplicationIconProvider [

	| testEditor githubItemNames gitlabItemNames |
	self assert: OPGitMenuGroup new iconName equals: #git.
	self assert: OPGitUploadToGitHubCommand new defaultMenuIconName equals: #github.
	self assert: OPGitDownloadFromGitHubCommand new defaultMenuIconName equals: #github.
	self assert: OPGitUploadToGitLabCommand new defaultMenuIconName equals: #gitlab.
	self assert: OPGitDownloadFromGitLabCommand new defaultMenuIconName equals: #gitlab.

	githubItemNames := #( 'Upload project to GitHub' 'Download project from GitHub' ).
	gitlabItemNames := #( 'Upload project to GitLab.com' 'Download project from GitLab.com' ).
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.
	testEditor openEmptyModel: OPTestContainerModel new.

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			toolbarPresenter focusedEditor: testEditor.
			self
				assertMenuItemsNamed: githubItemNames
				in: self gitMenuItemsFromToolbar
				haveLuminanceSatisfying: [ :luminance | luminance < 0.35 ]
				description: 'GitHub menu icon must remain dark in light theme' ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			toolbarPresenter refreshIcons.
			self
				assertMenuItemsNamed: githubItemNames
				in: self gitMenuItemsFromToolbar
				haveLuminanceSatisfying: [ :luminance | luminance > 0.65 ]
				description: 'GitHub menu icon must be adapted to bright luminance in dark theme'.
			self
				assertMenuItemsNamed: gitlabItemNames
				in: self gitMenuItemsFromToolbar
				haveLuminanceSatisfying: [ :luminance | luminance > 0.35 ]
				description: 'GitLab menu icon must retain readable brand contrast in dark theme' ].

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			toolbarPresenter refreshIcons.
			self
				assertMenuItemsNamed: githubItemNames
				in: self gitMenuItemsFromToolbar
				haveLuminanceSatisfying: [ :luminance | luminance < 0.35 ]
				description: 'Live theme refresh back to light must restore dark GitHub menu icon' ]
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
