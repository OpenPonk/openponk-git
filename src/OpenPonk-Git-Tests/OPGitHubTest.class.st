"
Integration tests for GitHub REST API client workflows against a local HTTP server.
"
Class {
	#name : 'OPGitHubTest',
	#superclass : 'TestCase',
	#instVars : [
		'server',
		'client'
	],
	#category : 'OpenPonk-Git-Tests-Model',
	#package : 'OpenPonk-Git-Tests',
	#tag : 'Model'
}

{ #category : 'private' }
OPGitHubTest >> baseUrl [
	^ 'http://localhost:' , server port asString
]

{ #category : 'running' }
OPGitHubTest >> setUp [
	super setUp.
	OPGHAuthor deleteSavedInstance.
	OPGHCommit deleteSavedInstance.
	OPGHCredentials deleteSavedInstance.
	server := ZnServer startOn: 0.
	client := OPGitHub new.
	client credentials token: 'ghp_testtoken'.
	client commit
		repository: 'openponk/test-repo';
		branch: 'main';
		message: 'Save diagram'.
	client author
		name: 'Test User';
		email: 'test@example.com'
]

{ #category : 'running' }
OPGitHubTest >> tearDown [
	server ifNotNil: [ server stop ].
	OPGHAuthor deleteSavedInstance.
	OPGHCommit deleteSavedInstance.
	OPGHCredentials deleteSavedInstance.
	super tearDown
]

{ #category : 'tests' }
OPGitHubTest >> testCommitChangesSignalsInformativeNotificationWithoutDeprecation [

	| memDir projectFile pngFile mockProjectController mockProject mockCanvas notifications deprecations |
	memDir := FileSystem memory root / 'gh-commit-notify'.
	memDir ensureCreateDirectory.
	projectFile := memDir / 'demo.opp'.
	pngFile := memDir / 'demo.png'.
	projectFile writeStreamDo: [ :s | s nextPutAll: 'PROJECT_BYTES' ].
	pngFile writeStreamDo: [ :s | s nextPutAll: 'PNG_BYTES' ].

	server onRequestRespond: [ :request |
			| uri |
			uri := request uri pathPrintString.
			ZnResponse ok: (ZnEntity json: ((uri endsWith: '/git/blobs')
						  ifTrue: [ '{"sha":"blob_sha"}' ]
						  ifFalse: [
								  (uri endsWith: '/branches/main')
									  ifTrue: [ '{"commit":{"sha":"head_sha"}}' ]
									  ifFalse: [
											  (uri endsWith: '/git/trees')
												  ifTrue: [ '{"sha":"new_tree_sha"}' ]
												  ifFalse: [
														  (uri endsWith: '/git/commits')
															  ifTrue: [ '{"sha":"new_commit_sha"}' ]
															  ifFalse: [ '{"ref":"refs/heads/main"}' ] ] ] ])) ].

	mockProject := Mock new.
	mockProject stub storageFile willReturn: projectFile.
	mockProjectController := Mock new.
	mockProjectController stub saveProject.
	mockProjectController stub project willReturn: mockProject.
	mockCanvas := Mock new.
	mockCanvas stub exportAsPng: pngFile.

	client stub apiURL willReturn: self baseUrl.
	notifications := OrderedCollection new.
	deprecations := OrderedCollection new.
	[
		[ client commitChangesForProject: mockProjectController withDiagram: mockCanvas ]
			on: InformativeNotification
			do: [ :notification |
					notifications add: notification messageText.
					notification resume ] ]
		on: Deprecation
		do: [ :deprecation |
				deprecations add: deprecation messageText.
				deprecation resume ].

	self assertEmpty: deprecations.
	self assertCollection: notifications hasSameElements: { 'Model uploaded to GitHub' }
]

{ #category : 'tests' }
OPGitHubTest >> testCommitChangesUploadsDistinctProjectAndPngFiles [

	| memDir projectFile pngFile mockProjectController mockProject mockCanvas uploadedPayloads finishedFiles |
	memDir := FileSystem memory root / 'gh-commit'.
	memDir ensureCreateDirectory.
	projectFile := memDir / 'demo.opp'.
	pngFile := memDir / 'demo.png'.
	projectFile writeStreamDo: [ :s | s nextPutAll: 'PROJECT_BYTES' ].
	pngFile writeStreamDo: [ :s | s nextPutAll: 'PNG_BYTES' ].

	uploadedPayloads := OrderedCollection new.
	server onRequestRespond: [ :request |
			| uri body |
			uri := request uri pathPrintString.
			body := (uri endsWith: '/git/blobs')
				        ifTrue: [
						        uploadedPayloads add: request entity contents.
						        OPJsonWriter toStringPretty: { ('sha' -> ('blob_sha_' , uploadedPayloads size asString)) } asDictionary ]
				        ifFalse: [
						        (uri endsWith: '/branches/main')
							        ifTrue: [ '{"commit":{"sha":"head_sha"}}' ]
							        ifFalse: [
									        (uri endsWith: '/git/trees')
										        ifTrue: [ '{"sha":"new_tree_sha"}' ]
										        ifFalse: [
												        (uri endsWith: '/git/commits')
													        ifTrue: [ '{"sha":"new_commit_sha"}' ]
													        ifFalse: [ '{"ref":"refs/heads/main"}' ] ] ] ].
			ZnResponse ok: (ZnEntity json: body) ].

	mockProject := Mock new.
	mockProject stub storageFile willReturn: projectFile.
	mockProjectController := Mock new.
	mockProjectController stub saveProject.
	mockProjectController stub project willReturn: mockProject.
	mockCanvas := Mock new.
	mockCanvas stub exportAsPng: pngFile.

	client stub apiURL willReturn: self baseUrl.
	finishedFiles := nil.
	client whenFinishedDo: [ :files | finishedFiles := files ].
	client commitChangesForProject: mockProjectController withDiagram: mockCanvas.

	self assert: uploadedPayloads size equals: 2.
	self
		assert: (uploadedPayloads first includesSubstring: 'PROJECT_BYTES' utf8Encoded base64Encoded)
		description: 'First blob must contain project file content'.
	self
		assert: (uploadedPayloads second includesSubstring: 'PNG_BYTES' utf8Encoded base64Encoded)
		description: 'Second blob must contain PNG file content'.
	self assertCollection: finishedFiles hasSameElements: {
			projectFile.
			pngFile }
]

{ #category : 'tests' }
OPGitHubTest >> testDefaultApiUrlAndCommitErrorOnMissingStorageFile [

	| mockProject mockProjectController |
	self assert: client apiURL equals: 'https://api.github.com'.

	mockProject := Mock new.
	mockProject stub storageFile willReturn: nil.
	mockProjectController := Mock new.
	mockProjectController stub saveProject.
	mockProjectController stub project willReturn: mockProject.

	self
		should: [ client commitChangesForProject: mockProjectController withDiagram: Mock new ]
		raise: Error
		withExceptionDo: [ :ex | self assert: ex messageText equals: 'Saving project failed' ]
]

{ #category : 'tests' }
OPGitHubTest >> testFetchAndSaveProjectFiles [

	| memDir savedPaths |
	server onRequestRespond: [ :request |
			| uri body |
			uri := request uri pathPrintString.
			body := (uri endsWith: '/branches/main')
				        ifTrue: [ '{"commit":{"sha":"commit123"}}' ]
				        ifFalse: [
						        (uri endsWith: '/git/commits/commit123')
							        ifTrue: [ '{"tree":{"sha":"tree456"}}' ]
							        ifFalse: [
									        (uri endsWith: '/git/trees/tree456')
										        ifTrue: [
										        '{"tree":[{"path":"model.opp","sha":"blob1"},{"path":"diagram.png","sha":"blob2"},{"path":"README.md","sha":"blob3"}]}' ]
										        ifFalse: [
												        OPJsonWriter toStringPretty: {
														        ('encoding' -> 'base64').
														        ('content' -> ((uri endsWith: '/git/blobs/blob1')
															          ifTrue: [ 'OPP_DATA' ]
															          ifFalse: [ 'PNG_DATA' ]) utf8Encoded base64Encoded) } asDictionary ] ] ].
			ZnResponse ok: (ZnEntity json: body) ].

	client stub apiURL willReturn: self baseUrl.
	memDir := FileSystem memory root / 'gh-fetch'.
	savedPaths := client fetchProjectAndSaveItTo: memDir.

	self assert: savedPaths size equals: 2.
	self assert: (memDir / 'model.opp') contents equals: 'OPP_DATA'.
	self assert: (memDir / 'diagram.png') contents equals: 'PNG_DATA'.
	self deny: (memDir / 'README.md') exists description: 'Non-project files must be filtered out'
]

{ #category : 'tests' }
OPGitHubTest >> testGetContentForJsonFileReturnsDecodedText [

	| jsonFile decoded |
	server onRequestRespond: [ :request |
			ZnResponse ok: (ZnEntity json: (OPJsonWriter toStringPretty: {
							  ('encoding' -> 'base64').
							  ('content' -> '{"ok":true}' utf8Encoded base64Encoded) } asDictionary)) ].
	client stub apiURL willReturn: self baseUrl.

	jsonFile := OPGHFile withPath: 'meta.json' withSha: 'jsonsha1'.
	decoded := client getContentFor: jsonFile.

	self assert: decoded equals: '{"ok":true}'.
	self assert: jsonFile encoding equals: 'base64'
]

{ #category : 'tests' }
OPGitHubTest >> testGetLastCommitShaSignalsMissingCommitProperty [

	server onRequestRespond: [ :request | ZnResponse ok: (ZnEntity json: '{}') ].
	client stub apiURL willReturn: self baseUrl.

	self
		should: [ client getLastCommitSha ]
		raise: Error
		withExceptionDo: [ :ex |
		self assert: ex messageText equals: 'GitHub server did not return "commit" property as part of the response' ]
]

{ #category : 'tests' }
OPGitHubTest >> testJsonEntityCreationEscapesSpecialCharactersAndHandlesEmptyTree [

	| expectedMessage commitEntity parsedCommit treeEntity parsedTree |
	expectedMessage := String streamContents: [ :stream | stream << 'Fix "quotes" and' << String lf << 'backslash \' ].
	client commit message: expectedMessage.
	client author name: 'Jane "Dev" Doe'.
	commitEntity := client getCommitEntityWithCommitSha: 'parent123' withTreeSha: 'tree456'.
	self assert: commitEntity contentType equals: ZnMimeType applicationJson.
	parsedCommit := NeoJSONReader fromString: commitEntity contents.
	self assert: (parsedCommit at: 'message') equals: expectedMessage.
	self assert: ((parsedCommit at: 'author') at: 'name') equals: 'Jane "Dev" Doe'.
	self assert: ((parsedCommit at: 'author') at: 'email') equals: 'test@example.com'.
	self assertCollection: (parsedCommit at: 'parents') equals: #( 'parent123' ).
	self assert: (parsedCommit at: 'tree') equals: 'tree456'.

	treeEntity := client getTreeEntityFor: #(  ) withLastCommitSha: 'base789'.
	self assert: treeEntity contentType equals: ZnMimeType applicationJson.
	parsedTree := NeoJSONReader fromString: treeEntity contents.
	self assert: (parsedTree at: 'base_tree') equals: 'base789'.
	self assertEmpty: (parsedTree at: 'tree')
]
