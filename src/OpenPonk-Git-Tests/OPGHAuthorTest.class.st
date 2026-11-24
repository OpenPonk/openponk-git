"
Unit tests for Git author metadata validation and singleton persistence.
"
Class {
	#name : 'OPGHAuthorTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Git-Tests-Model',
	#package : 'OpenPonk-Git-Tests',
	#tag : 'Model'
}

{ #category : 'running' }
OPGHAuthorTest >> tearDown [
	OPGHAuthor deleteSavedInstance.
	super tearDown
]

{ #category : 'tests' }
OPGHAuthorTest >> testAccessorsAndSingletonLifecycle [

	| author |
	OPGHAuthor deleteSavedInstance.
	self assert: OPGHAuthor savedInstance identicalTo: nil.

	author := OPGHAuthor getInstance.
	author
		name: 'Jane Doe';
		email: 'jane@example.com'.
	self assert: author name equals: 'Jane Doe'.
	self assert: author email equals: 'jane@example.com'.

	OPGHAuthor savedInstance: author.
	self assert: OPGHAuthor savedInstance identicalTo: author.
	self assert: OPGHAuthor getInstance identicalTo: author.
	OPGHAuthor deleteSavedInstance.
	self assert: OPGHAuthor savedInstance identicalTo: nil
]
