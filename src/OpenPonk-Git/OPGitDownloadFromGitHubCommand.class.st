"
A model command that fetches and imports an OpenPonk project directly from a GitHub repository.
"
Class {
	#name : 'OPGitDownloadFromGitHubCommand',
	#superclass : 'OPGitCommand',
	#category : 'OpenPonk-Git-Commands',
	#package : 'OpenPonk-Git',
	#tag : 'Commands'
}

{ #category : 'activation' }
OPGitDownloadFromGitHubCommand class >> modelMenuActivation [
	<classAnnotation>
	^ OPModelMenuActivation
		byItemOf: OPGitMenuGroup
		order: 20
		for: OPEditor
]

{ #category : 'accessing' }
OPGitDownloadFromGitHubCommand >> defaultMenuIconName [
	"Answers the GitHub icon name so Spec menu builders resolve it through the application icon provider."

	^ #github
]

{ #category : 'accessing' }
OPGitDownloadFromGitHubCommand >> defaultMenuItemName [
	"Answers the display name of the GitHub download command."
	^ 'Download project from GitHub'
]

{ #category : 'execution' }
OPGitDownloadFromGitHubCommand >> execute [
	"Starts the download and fetch process from GitHub."
	(OPGitHub withSpApplication: self editor application) startFetchProcess
]
