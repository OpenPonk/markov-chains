"
Event fired when the Markov Chain recognizer fails to progress, typically due to unmatched inputs or missing valid probability transitions.
"
Class {
	#name : 'OPMcRecognizerFailure',
	#superclass : 'OPMcRecognizerEvent',
	#instVars : [
		'reason'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'instance creation' }
OPMcRecognizerFailure class >> place: aPlace reason: aString [

	^ (self place: aPlace)
		  reason: aString;
		  yourself
]

{ #category : 'accessing' }
OPMcRecognizerFailure >> reason [

	^ reason ifNil: [ '' ]
]

{ #category : 'accessing' }
OPMcRecognizerFailure >> reason: aString [

	reason := aString
]
