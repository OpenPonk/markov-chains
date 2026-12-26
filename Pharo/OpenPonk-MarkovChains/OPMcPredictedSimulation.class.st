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
OPMcPredictedSimulation >> buildLayout [

	| boxLayout |
	boxLayout := SpBoxLayout newTopToBottom
		             spacing: 4;
		             yourself.
	isStale ifTrue: [ boxLayout add: self staleBannerLayout height: self class toolbarHeight ].
	boxLayout
		add: self inputRowLayout height: self class toolbarHeight;
		add: self controlButtonsRowLayout height: self class toolbarHeight;
		add: self navigationRowLayout height: self class toolbarHeight.
	failureMessage isNotEmpty ifTrue: [ boxLayout add: failureLabel height: self class toolbarHeight ].
	boxLayout
		add: (SpScrollableLayout with: (SpBoxLayout newLeftToRight
						  add: letterPanel;
						  yourself))
		height: 50;
		add: 'List of States' expand: false;
		add: self statesTableLayout.
	^ boxLayout
]

{ #category : 'private' }
OPMcPredictedSimulation >> canStartSimulation [

	^ self preconditions
]

{ #category : 'private' }
OPMcPredictedSimulation >> clearExtraResetState [

	letterPanel data: ''
]

{ #category : 'initialization' }
OPMcPredictedSimulation >> connectPresenters [

	super connectPresenters.
	inputLabel label: 'Input:'.
	separatorLabel label: 'Separated by:'.
	separatorInput text: ','.
	letterPanel data: ''
]

{ #category : 'layout' }
OPMcPredictedSimulation >> controlButtonsRowLayout [

	^ super controlButtonsRowLayout
		  add: separatorLabel width: 80;
		  add: separatorInput width: 60;
		  yourself
]

{ #category : 'private' }
OPMcPredictedSimulation >> handleRecognizerFailure: aRecognizer [

	self letterPanel changeBoxAt: aRecognizer inputPositionExclNil to: #failure
]

{ #category : 'initialization' }
OPMcPredictedSimulation >> initializePresenters [

	separatorLabel := self newLabel.
	separatorInput := self newTextInput.
	letterPanel := self instantiate: OPMcTerminalPanelPresenter.
	super initializePresenters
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
OPMcPredictedSimulation >> simulationTitlePrefix [

	^ 'Predicted Markov Chain Simulation'
]

{ #category : 'private' }
OPMcPredictedSimulation >> startRecognizer [

	recognizer
		predictedInput: self inputData
		startingAt: (diagramController model states detect: [ :each | each name = self inputData first asString ])
		for: '0'.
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
