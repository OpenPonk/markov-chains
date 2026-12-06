"
Spec presenter managing a predictive simulation mode for Markov Chains.
Extends the standard simulator with a visual terminal panel for sequential sequence prediction.
"
Class {
	#name : 'OPMcPredictedSimulation',
	#superclass : 'OPMcSimulator',
	#instVars : [
		'separatorLabel',
		'separatorInput',
		'letterPanel'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'layout' }
OPMcPredictedSimulation class >> controlButtonsRowLayout [

	^ super controlButtonsRowLayout
		  add: #separatorLabel width: 80;
		  add: #separatorInput width: 60;
		  yourself
]

{ #category : 'layout' }
OPMcPredictedSimulation class >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: self inputRowLayout height: self toolbarHeight;
		  add: self controlButtonsRowLayout height: self toolbarHeight;
		  add: self navigationRowLayout height: self toolbarHeight;
		  add: self pauseResumeRowLayout height: self toolbarHeight;
		  add: (SpScrollableLayout with: (SpBoxLayout newLeftToRight
						    add: #letterPanel;
						    yourself))
		  height: 50;
		  add: 'List of States' expand: false;
		  add: self statesTableLayout;
		  yourself
]

{ #category : 'private' }
OPMcPredictedSimulation >> canStartSimulation [

	^ self preconditions
]

{ #category : 'initialization' }
OPMcPredictedSimulation >> connectPresenters [

	super connectPresenters.
	inputLabel label: 'Input:'.
	separatorLabel label: 'Separated by:'.
	separatorInput text: ','.
	letterPanel data: ''
]

{ #category : 'private' }
OPMcPredictedSimulation >> handleRecognizerFailure: aRecognizer [

	self letterPanel changeBoxAt: aRecognizer inputPositionExclNil to: #failure
]

{ #category : 'initialization' }
OPMcPredictedSimulation >> initializePresenters [

	super initializePresenters.
	separatorLabel := self newLabel.
	separatorInput := self newTextInput.
	letterPanel := self instantiate: OPMcTerminalPanelPresenter
]

{ #category : 'actions' }
OPMcPredictedSimulation >> inputData [
	"^self input text"

	^ self separatorInput text
		ifEmpty: [ self input text trim asArray collect: #asString ]
		ifNotEmpty: [ :sep | ^ ((self input text splitOn: sep) collect: #trim) removeAllSuchThat: #isEmpty ]
]

{ #category : 'accessing' }
OPMcPredictedSimulation >> inputPresenters [

	^ super inputPresenters , { separatorInput }
]

{ #category : 'accessing' }
OPMcPredictedSimulation >> letterPanel [
	^ letterPanel
]

{ #category : 'preconditions' }
OPMcPredictedSimulation >> preconditions [

	| parsedInput firstStateName |
	parsedInput := self inputData.
	parsedInput ifEmpty: [
			UIManager default abort: 'No input states provided'.
			^ false ].
	firstStateName := parsedInput first asString.
	diagramController model states detect: [ :each | each name = firstStateName ] ifNone: [
			UIManager default abort: (String streamContents: [ :stream |
						 stream nextPutAll: 'No state named '.
						 stream nextPutAll: firstStateName.
						 stream nextPutAll: ' found' ]).
			^ false ].
	^ true
]

{ #category : 'private' }
OPMcPredictedSimulation >> runRecognizerToEnd [

	recognizer nextUpToEndPredicted
]

{ #category : 'accessing' }
OPMcPredictedSimulation >> separatorInput [
	^ separatorInput
]

{ #category : 'accessing' }
OPMcPredictedSimulation >> separatorLabel [
	^ separatorLabel
]

{ #category : 'private' }
OPMcPredictedSimulation >> startRecognizer [

	recognizer
		predictedInput: self inputData
		startingAt: (diagramController model states detect: [ :each | each name = self inputData first asString ])
		for: self idleData.
	letterPanel data: self inputData
]

{ #category : 'private' }
OPMcPredictedSimulation >> stepRecognizerBack [

	recognizer backPredicted
]

{ #category : 'private' }
OPMcPredictedSimulation >> stepRecognizerNext [

	recognizer nextPredicted
]

{ #category : 'private' }
OPMcPredictedSimulation >> stopRecognizer [

	recognizer stopPredicted
]

{ #category : 'actions' }
OPMcPredictedSimulation >> watchRecognizer: aRecognizer [

	super watchRecognizer: aRecognizer.
	aRecognizer
		when: OPMcRecognizerEvent
		do: [ :ann |
				(ann isKindOf: OPMcRecognizerFailure) not & ann place isState ifTrue: [
					self letterPanel changeBoxAt: aRecognizer inputPositionExclNil to: #success ].
				ann place isTransition ifTrue: [ self letterPanel changeBoxAt: aRecognizer inputPositionExclNil to: #processed ] ]
		for: self
]
