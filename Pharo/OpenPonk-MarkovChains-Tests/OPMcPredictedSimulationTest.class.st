"
Unit tests for the Markov Chain predicted simulation presenter, verifying single recognizer initialization, precondition validation, separator input parsing, terminal panel updates, and button state transitions.
"
Class {
	#name : 'OPMcPredictedSimulationTest',
	#superclass : 'TestCase',
	#instVars : [
		'project',
		'projectController',
		'markovChain',
		'stateAlpha',
		'stateBeta',
		'stateGamma',
		'diagramController',
		'simulator',
		'window'
	],
	#category : 'OpenPonk-MarkovChains-Tests-Simulations',
	#package : 'OpenPonk-MarkovChains-Tests',
	#tag : 'Simulations'
}

{ #category : 'running' }
OPMcPredictedSimulationTest >> setUp [

	| transitionAlphaBeta transitionBetaGamma |
	super setUp.
	markovChain := OPMc named: 'Predicted Simulator Test Chain'.
	stateAlpha := OPMcState named: 'a'.
	stateBeta := OPMcState named: 'b'.
	stateGamma := OPMcState named: 'c'.
	transitionAlphaBeta := OPMcTransition from: stateAlpha to: stateBeta named: '1.0'.
	transitionBetaGamma := OPMcTransition from: stateBeta to: stateGamma named: '1.0'.
	markovChain addAll: {
			stateAlpha.
			stateBeta.
			stateGamma.
			transitionAlphaBeta.
			transitionBetaGamma }.
	project := OPProject named: 'McPredictedSimulationTest'.
	project addModel: markovChain.
	projectController := OPProjectController forProject: project.
	diagramController := OPMcController new.
	projectController addDiagramController: diagramController.
	diagramController model: markovChain.
	diagramController diagramElement: (OPOpenPonkDiagram forModelElement: markovChain).
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: RSCanvas new;
			 yourself).
	diagramController showAllElements.
	simulator := OPMcPredictedSimulation new.
	simulator diagramController: diagramController.
	window := simulator asWindow
]

{ #category : 'running' }
OPMcPredictedSimulationTest >> tearDown [

	OPSimulationRegistry default closeAll.
	window ifNotNil: [
			window isOpen ifTrue: [ window close ].
			window := nil ].
	simulator ifNotNil: [ simulator closed ].
	simulator := nil.
	diagramController := nil.
	projectController := nil.
	project := nil.
	markovChain := nil.
	stateAlpha := nil.
	stateBeta := nil.
	stateGamma := nil.
	super tearDown
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testInitializeCreatesSingleRecognizer [

	| createdCount createdInstance |
	createdCount := 0.
	OPMcRecognizer stub new will: [
			createdCount := createdCount + 1.
			OPMcRecognizer basicNew initialize ].

	createdInstance := OPMcPredictedSimulation new.

	self assert: createdCount equals: 1.
	self assert: createdInstance recognizer class identicalTo: OPMcRecognizer
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testPlayPauseStopAndStaleStateForPredictedSimulation [

	| waitingSemaphore completedSemaphore modelViewModel |
	simulator uiDispatcher: [ :aBlock | aBlock value ].
	simulator input text: 'a,b,c'.

	simulator startButton click.
	self deny: simulator separatorInput isEnabled description: 'Start must disable separatorInput'.
	self assert: simulator resetButton isEnabled description: 'Start must keep resetButton enabled'.
	self assert: simulator runButton label equals: 'Play'.

	waitingSemaphore := Semaphore new.
	simulator playbackRunner stepCycleWaiter: [ :elapsedMs :delayMs :waitSemaphore |
			waitingSemaphore signal.
			waitSemaphore waitTimeoutMilliseconds: 5000 ].
	simulator runButton click.
	self deny: (waitingSemaphore waitTimeoutSeconds: 2) description: 'Play must start background predicted stepping'.
	self assert: simulator runButton label equals: 'Pause'.
	self deny: simulator separatorInput isEnabled description: 'Play must keep separatorInput disabled'.

	simulator runButton click.
	self deny: simulator playbackRunner isRunning description: 'Pause must stop predicted playback immediately'.
	self assert: simulator runButton label equals: 'Play'.

	completedSemaphore := Semaphore new.
	simulator playbackRunner
		stepCycleWaiter: [ :elapsedMs :delayMs :waitSemaphore |  ];
		onStopped: [ :delayMs :maxSteps |
				simulator handlePlaybackStopped.
				completedSemaphore signal ].
	simulator runButton click.
	self deny: (completedSemaphore waitTimeoutSeconds: 2) description: 'Resuming Play must finish predicted run'.
	self assert: (simulator recognizer activationsOf: stateGamma) equals: 1.

	modelViewModel := projectController viewModelRegistry viewModelFor: markovChain.
	projectController undoManager execute: (OPPropertyChangeCommand
			 viewModel: modelViewModel
			 selector: #name:
			 oldValue: 'Predicted Simulator Test Chain'
			 newValue: 'Updated Predicted Chain').
	self assert: simulator isStale description: 'Root model edit must mark started predicted simulation stale'.
	self assert: window title equals: 'Predicted Markov Chain Simulation — Updated Predicted Chain'.
	self assert: simulator resetButton isEnabled description: 'Reset must be enabled when stale'.

	simulator stopButton click.
	self assert: simulator separatorInput isEnabled description: 'Stop must re-enable separatorInput'.
	self deny: simulator isStale description: 'Stop must clear stale state'.
	self deny: simulator runButton isEnabled description: 'Stop must disable Play button'
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testPreconditionsHandlesEmptyInputDataAndMissingStartState [

	| abortMessages |
	abortMessages := OrderedCollection new.
	(UIManager default stub abort: Any) will: [ :message | abortMessages add: message ].

	simulator separatorInput text: ','.
	simulator input text: ',,,'.
	self deny: simulator preconditions description: 'Empty parsed inputData must fail preconditions without crashing'.
	self assert: abortMessages size equals: 1.

	abortMessages removeAll.
	simulator input text: 'missing,b'.
	simulator startButton click.
	self assert: abortMessages size equals: 1.
	self assert: abortMessages first equals: 'No state named missing found'.
	self assert: simulator startButton isEnabled description: 'Failed preconditions must keep startButton enabled'
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testPredictedFailureDisplaysInlineReasonAndClearsOnReset [

	simulator input text: 'a,z'.
	simulator startButton click.
	simulator nextButton click.

	self
		assert: (simulator failureMessage includesSubstring: 'z')
		description: 'Predicted mismatch must display inline failure message naming missing target'.
	self assert: simulator failureLabel label equals: simulator failureMessage.

	simulator resetButton click.
	self assertEmpty: simulator failureMessage.
	self assertEmpty: simulator failureLabel label.
	self deny: simulator stopButton isEnabled description: 'Reset while started must stop predicted simulation cleanly'
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testSeparatorInputParsingAndAccessors [

	self assert: simulator inputLabel label equals: 'Input:'.
	self assert: simulator separatorLabel label equals: 'Separated by:'.
	self assert: simulator separatorInput text equals: ','.

	simulator input text: 'a, b , , c'.
	self assert: simulator startButton isEnabled description: 'Non-empty input must enable startButton'.
	self assert: simulator inputData equals: (OrderedCollection with: 'a' with: 'b' with: 'c').

	simulator separatorInput text: ''.
	simulator input text: ' abc '.
	self assert: simulator inputData equals: #( 'a' 'b' 'c' ).

	simulator input text: ''.
	self deny: simulator startButton isEnabled description: 'Clearing input must disable startButton'
]

{ #category : 'tests' }
OPMcPredictedSimulationTest >> testSteppingBackToEmptyAndResetAction [

	simulator input text: 'a,b,c'.

	simulator startButton click.
	self deny: simulator backButton isEnabled description: 'Back button must be disabled right after start'.
	self assert: simulator nextButton isEnabled description: 'Next button must be enabled after start'.

	simulator nextButton click.
	self assert: simulator backButton isEnabled description: 'Back button must be enabled after nextPredicted'.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 1.

	simulator backButton click.
	self deny: simulator backButton isEnabled description: 'Back button must disable when consumed stack is empty'.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 0.
	self assert: simulator nextButton isEnabled description: 'Next button must stay enabled after backPredicted'.
	self assert: simulator runButton isEnabled description: 'Play button must stay enabled after backPredicted'.

	simulator nextButton click.
	simulator stopButton click.
	self assert: simulator resetButton isEnabled description: 'Stop must enable resetButton'.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 1.

	simulator resetButton click.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 0.
	self assert: simulator letterPanel data equals: ''
]
