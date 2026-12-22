"
Spec presenter managing the visualization and execution of the Markov Chain simulation within the editor.
Observes recognizer events and triggers diagram highlighting based on state activations.
"
Class {
	#name : 'OPMcSimulator',
	#superclass : 'SpPresenter',
	#instVars : [
		'diagramController',
		'recognizer',
		'input',
		'inputLabel',
		'startButton',
		'stopButton',
		'resetButton',
		'backButton',
		'nextButton',
		'idleLabel',
		'idleInput',
		'runButton',
		'pauseButton',
		'resumeButton',
		'stateTable',
		'highlighter',
		'highlightedPlace',
		'highlightRole'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'layout' }
OPMcSimulator class >> controlButtonsRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: #startButton;
		  add: #stopButton;
		  add: #resetButton;
		  yourself
]

{ #category : 'layout' }
OPMcSimulator class >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: self inputRowLayout height: self toolbarHeight;
		  add: self controlButtonsRowLayout height: self toolbarHeight;
		  add: self navigationRowLayout height: self toolbarHeight;
		  add: self pauseResumeRowLayout height: self toolbarHeight;
		  add: 'List of States' expand: false;
		  add: self statesTableLayout;
		  yourself
]

{ #category : 'layout' }
OPMcSimulator class >> inputRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: #inputLabel width: 40;
		  add: #input;
		  add: #idleLabel width: 45;
		  add: #idleInput width: 60;
		  yourself
]

{ #category : 'layout' }
OPMcSimulator class >> navigationRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: #backButton;
		  add: #nextButton;
		  add: #runButton;
		  add: SpNullPresenter new;
		  yourself
]

{ #category : 'layout' }
OPMcSimulator class >> pauseResumeRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: #pauseButton;
		  add: #resumeButton;
		  add: SpNullPresenter new;
		  yourself
]

{ #category : 'layout' }
OPMcSimulator class >> statesTableLayout [

	^ SpBoxLayout newLeftToRight
		  add: #stateTable;
		  yourself
]

{ #category : 'actions' }
OPMcSimulator >> backAction [

	self stepRecognizerBack.
	recognizer consumed ifEmpty: [ backButton disable ].
	nextButton enable.
	runButton enable.
	self listOfStates
]

{ #category : 'actions' }
OPMcSimulator >> backButton [
	^ backButton
]

{ #category : 'private' }
OPMcSimulator >> canStartSimulation [

	^ true
]

{ #category : 'initialization' }
OPMcSimulator >> connectPresenters [

	super connectPresenters.
	inputLabel label: 'Steps'.
	input whenTextChangedDo: [ :text | 
		text
			ifEmpty: [ startButton disable ]
			ifNotEmpty: [ startButton enable ] ].
	idleLabel label: 'Idle [s]:'.
	idleInput text: '0.1'.
	startButton
		label: 'Start';
		iconName: #glamorousThrough;
		action: [ self startAction ];
		disable.
	stopButton
		label: 'Stop';
		iconName: #stop;
		action: [ self stopAction ];
		disable.
	resetButton
		label: 'Reset';
		iconName: #smallUpdate;
		action: [ self resetAction ];
		disable.
	backButton
		label: 'Back';
		iconName: #back;
		action: [ self backAction ];
		disable.
	nextButton
		label: 'Next';
		iconName: #forward;
		action: [ self nextAction ];
		disable.
	runButton
		label: 'Run';
		iconName: #smallDoIt;
		action: [ self runAction ];
		disable.
	pauseButton 
		label: 'Pause';
		iconName: #testYellow;
		action: [ self pauseAction ];
		disable.
	resumeButton 
		label: 'Resume';
		iconName: #smallDoIt;
		action: [ self resumeAction ];
		disable.
	stateTable 
		addColumn: (SpStringTableColumn title: 'States' evaluated: #name);
		addColumn: (SpStringTableColumn title: 'Enterings' evaluated: #activations)
	
]

{ #category : 'accessing' }
OPMcSimulator >> diagramTheme [

	^ diagramController diagramElement ifExists: [ :diagram | diagram diagramTheme ] else: [ OPDiagramTheme current ]
]

{ #category : 'private' }
OPMcSimulator >> handleRecognizerFailure: aRecognizer [
	"Hook for subclasses reacting to recognizer failure."

	
]

{ #category : 'accessing' }
OPMcSimulator >> highlightColorForRole: aRoleSymbol [

	aRoleSymbol == #success ifTrue: [ ^ self diagramTheme successColor ].
	aRoleSymbol == #failure ifTrue: [ ^ self diagramTheme errorColor ].
	^ self diagramTheme warningColor
]

{ #category : 'accessing' }
OPMcSimulator >> highlighter [

	^ highlighter ifNil: [
			  highlighter := OPDiagramHighlighter
				                 on: diagramController
				                 layer: #simulationState
				                 priority: OPDiagramHighlighter simulationStatePriority ]
]

{ #category : 'actions' }
OPMcSimulator >> idleData [

	^ self idleInput text
]

{ #category : 'actions' }
OPMcSimulator >> idleInput [
	^ idleInput
]

{ #category : 'actions' }
OPMcSimulator >> idleLabel [
	^ idleLabel
]

{ #category : 'initialization' }
OPMcSimulator >> initialize [

	recognizer := OPMcRecognizer new.
	self watchRecognizer: recognizer.
	super initialize
]

{ #category : 'initialization' }
OPMcSimulator >> initializePresenters [

	inputLabel := self newLabel.
	input := self newTextInput.
	idleLabel := self newLabel.
	idleInput := self newTextInput.
	startButton := self newButton.
	stopButton := self newButton.
	resetButton := self newButton.
	backButton := self newButton.
	nextButton := self newButton.
	runButton := self newButton.
	pauseButton := self newButton.
	resumeButton := self newButton.
	stateTable := self newTable.
	
]

{ #category : 'initialization' }
OPMcSimulator >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	aWindow
		initialExtent: 400 @ 400;
		title: 'Markov Chain Simulator';
		whenClosedDo: [ OPDiagramTheme announcer unsubscribe: self ]
]

{ #category : 'actions' }
OPMcSimulator >> input [
	^ input
]

{ #category : 'actions' }
OPMcSimulator >> inputData [

	^ self input text
]

{ #category : 'actions' }
OPMcSimulator >> inputLabel [
	^ inputLabel
]

{ #category : 'accessing' }
OPMcSimulator >> inputPresenters [

	^ {
		  input.
		  idleInput }
]

{ #category : 'actions' }
OPMcSimulator >> listOfStates [ 
		
	stateTable
		items: recognizer allStates;
		sortingBlock: [ :a :b | a name < b name ]
		
]

{ #category : 'actions' }
OPMcSimulator >> nextAction [

	backButton enable.
	recognizer resume.
	self stepRecognizerNext.
	self listOfStates
]

{ #category : 'actions' }
OPMcSimulator >> nextButton [
	^ nextButton
]

{ #category : 'actions' }
OPMcSimulator >> openOn: aDiagramController [

	diagramController := aDiagramController.
	self application: aDiagramController editor application.
	self open
]

{ #category : 'actions' }
OPMcSimulator >> pauseAction [

	input disable.
	idleInput disable.
	startButton disable.
	stopButton enable.
	backButton enable.
	nextButton enable.
	pauseButton disable.
	resumeButton enable.
	recognizer pause.
	self listOfStates
]

{ #category : 'actions' }
OPMcSimulator >> pauseButton [
	^ pauseButton
]

{ #category : 'accessing' }
OPMcSimulator >> recognizer [
	^ recognizer
]

{ #category : 'updating' }
OPMcSimulator >> refreshButtonIcons [

	startButton icon: (self iconNamed: #glamorousThrough).
	stopButton icon: (self iconNamed: #stop).
	resetButton icon: (self iconNamed: #smallUpdate).
	backButton icon: (self iconNamed: #back).
	nextButton icon: (self iconNamed: #forward).
	runButton icon: (self iconNamed: #smallDoIt).
	pauseButton icon: (self iconNamed: #testYellow).
	resumeButton icon: (self iconNamed: #smallDoIt)
]

{ #category : 'updating' }
OPMcSimulator >> refreshTheme [

	self refreshButtonIcons.
	(highlightedPlace isNotNil and: [ highlightRole isNotNil ]) ifTrue: [
		self highlighter highlightStrokeOfModel: highlightedPlace color: (self highlightColorForRole: highlightRole) ]
]

{ #category : 'actions' }
OPMcSimulator >> resetAction [

	highlightedPlace := nil.
	highlightRole := nil.
	self highlighter clearAll.
	self resetStateEntries.
	stateTable items: #(  )
]

{ #category : 'actions' }
OPMcSimulator >> resetButton [
	^ resetButton
]

{ #category : 'actions' }
OPMcSimulator >> resetStateEntries [
	diagramController model states
		do: [ :state | state counterReset ]
]

{ #category : 'actions' }
OPMcSimulator >> resumeAction [

	self inputPresenters do: #disable.
	startButton disable.
	stopButton enable.
	backButton disable.
	nextButton disable.
	pauseButton enable.
	resumeButton disable.
	recognizer resume.
	self runRecognizerToEnd
]

{ #category : 'actions' }
OPMcSimulator >> resumeButton [
	^ resumeButton
]

{ #category : 'actions' }
OPMcSimulator >> runAction [

	nextButton disable.
	backButton disable.
	runButton disable.
	pauseButton enable.
	self runRecognizerToEnd
]

{ #category : 'actions' }
OPMcSimulator >> runButton [
	^ runButton
]

{ #category : 'private' }
OPMcSimulator >> runRecognizerToEnd [

	recognizer nextUpToEnd
]

{ #category : 'actions' }
OPMcSimulator >> startAction [

	self canStartSimulation ifFalse: [ ^ self ].
	self inputPresenters do: #disable.
	startButton disable.
	stopButton enable.
	backButton disable.
	nextButton enable.
	runButton enable.
	resetButton disable.
	self resetAction.
	self startRecognizer
]

{ #category : 'actions' }
OPMcSimulator >> startButton [
	^ startButton
]

{ #category : 'private' }
OPMcSimulator >> startRecognizer [

	recognizer input: self inputData startingAt: (diagramController model states detect: #isNormal) for: self idleData
]

{ #category : 'private' }
OPMcSimulator >> stepRecognizerBack [

	recognizer back
]

{ #category : 'private' }
OPMcSimulator >> stepRecognizerNext [

	recognizer next
]

{ #category : 'actions' }
OPMcSimulator >> stopAction [

	self inputPresenters do: #enable.
	startButton enable.
	stopButton disable.
	backButton disable.
	nextButton disable.
	runButton disable.
	resetButton enable.
	pauseButton disable.
	resumeButton disable.
	self stopRecognizer.
	highlightedPlace := nil.
	highlightRole := nil.
	self highlighter clearAll
]

{ #category : 'actions' }
OPMcSimulator >> stopButton [
	^ stopButton
]

{ #category : 'private' }
OPMcSimulator >> stopRecognizer [

	recognizer stop
]

{ #category : 'actions' }
OPMcSimulator >> watchRecognizer: aRecognizer [

	aRecognizer
		when: OPMcRecognizerSuccess
		do: [ :ann |
				highlightedPlace := ann place.
				highlightRole := #success.
				self highlighter highlightStrokeOfModel: ann place color: (self highlightColorForRole: #success).
				nextButton disable.
				backButton enable.
				pauseButton disable.
				runButton disable.
				self listOfStates ]
		for: self.
	aRecognizer
		when: OPMcRecognizerFailure
		do: [ :ann |
				highlightedPlace := ann place.
				highlightRole := #failure.
				self highlighter highlightStrokeOfModel: ann place color: (self highlightColorForRole: #failure).
				nextButton disable.
				backButton enable.
				pauseButton disable.
				runButton disable.
				self listOfStates.
				self handleRecognizerFailure: aRecognizer ]
		for: self.
	aRecognizer
		when: OPMcRecognizerLeave
		do: [ :ann |
				highlightedPlace == ann place ifTrue: [
						highlightedPlace := nil.
						highlightRole := nil ].
				self highlighter restoreModel: ann place ]
		for: self.
	aRecognizer
		when: OPMcRecognizerEnter
		do: [ :ann |
				highlightedPlace := ann place.
				highlightRole := #enter.
				self highlighter highlightStrokeOfModel: ann place color: (self highlightColorForRole: #enter) ]
		for: self
]
