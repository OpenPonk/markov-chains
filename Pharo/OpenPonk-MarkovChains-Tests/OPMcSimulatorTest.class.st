"
Unit tests for the Markov Chain random simulator presenter, verifying presenter wiring, button state transitions, deterministic stepping, recognizer failure highlighting, and dark-theme terminal box colors.
"
Class {
	#name : 'OPMcSimulatorTest',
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
OPMcSimulatorTest >> setUp [

	| transitionAlphaBeta transitionBetaGamma |
	super setUp.
	markovChain := OPMc named: 'Simulator Test Chain'.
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
	project := OPProject named: 'McSimulatorTest'.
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
	simulator := OPMcSimulator new.
	simulator diagramController: diagramController.
	window := simulator asWindow
]

{ #category : 'running' }
OPMcSimulatorTest >> tearDown [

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
OPMcSimulatorTest >> testAsyncDeferredPlayFinishesImmediatelyWithoutEnteringStepDelayWait [

	| deferredQueue queuedSemaphore enteredDelayWait |
	deferredQueue := OrderedCollection new.
	queuedSemaphore := Semaphore new.
	enteredDelayWait := false.
	simulator uiDispatcher: [ :aBlock |
			deferredQueue addLast: aBlock.
			queuedSemaphore signal ].
	simulator playbackRunner
		delay: 5000;
		stepCycleWaiter: [ :elapsedMs :delayMs :waitSemaphore |
				enteredDelayWait := true.
				waitSemaphore waitTimeoutMilliseconds: 5000 ].
	[
		simulator input text: '2'.
		simulator startAction.
		2 timesRepeat: [ simulator nextAction ].
		self assert: simulator recognizer canContinue description: 'One final step must remain before Play'.

		simulator runAction.
		self deny: (queuedSemaphore waitTimeoutSeconds: 2) description: 'Play must queue the final step on the UI dispatcher'.
		deferredQueue removeFirst value.
		self deny: simulator recognizer canContinue description: 'Executing the final deferred step must finish simulation'.

		self
			deny: (queuedSemaphore waitTimeoutMilliseconds: 300)
			description: 'Playback must dispatch stopped notification immediately after the final step without waiting for delay'.
		[ deferredQueue isNotEmpty ] whileTrue: [ deferredQueue removeFirst value ].

		self deny: enteredDelayWait description: 'Final step completion must not enter the step delay wait'.
		self deny: simulator playbackRunner isRunning description: 'Playback runner must stop immediately after final step'.
		self assert: simulator runButton label equals: 'Play'.
		self assert: simulator backButton isEnabled description: 'Back button must re-enable immediately after final step' ] ensure: [
		simulator playbackRunner stop ]
]

{ #category : 'tests' }
OPMcSimulatorTest >> testCanStartSimulationRejectsInvalidTransitionProbabilities [

	| abortMessages invalidTransition unnamedSource unnamedTarget companionTransition |
	abortMessages := OrderedCollection new.
	(UIManager default stub abort: Any) will: [ :message | abortMessages add: message ].
	[
		simulator input text: '2'.
		invalidTransition := OPMcTransition from: stateGamma to: stateAlpha.
		markovChain add: invalidTransition.

		self deny: simulator canStartSimulation description: 'Blank transition probability must fail preconditions'.
		self assert: abortMessages size equals: 1.
		self
			assert: (abortMessages first includesSubstring: 'c')
			description: 'Invalid probability abort message must identify the offending transition source'.

		invalidTransition name: 'abc'.
		self deny: simulator canStartSimulation description: 'Non-numeric transition probability must fail preconditions'.
		self assert: abortMessages size equals: 2.

		invalidTransition name: '-0.5'.
		self deny: simulator canStartSimulation description: 'Negative transition probability must fail preconditions'.
		self assert: abortMessages size equals: 3.

		unnamedSource := OPMcState new
			                 name: nil;
			                 yourself.
		unnamedTarget := OPMcState new
			                 name: nil;
			                 yourself.
		invalidTransition
			source: unnamedSource;
			target: unnamedTarget;
			name: nil.
		self deny: simulator canStartSimulation description: 'Nil probability on unnamed states must fail preconditions cleanly'.
		self
			assert: (abortMessages last includesSubstring: 'unnamed')
			description: 'Abort message for unnamed endpoints must use unnamed fallback'.

		companionTransition := OPMcTransition from: stateGamma to: stateGamma named: '1.0'.
		markovChain add: companionTransition.
		invalidTransition
			source: stateGamma;
			target: stateAlpha;
			name: '0'.
		self
			assert: simulator canStartSimulation
			description: 'Zero transition probability must be accepted when outgoing probabilities sum to 1.0' ] ensure: [
		UIManager default recoverFromGHMutation ]
]

{ #category : 'tests' }
OPMcSimulatorTest >> testCanStartSimulationValidatesOutgoingProbabilitySumAndAcceptsFractions [

	| abortMessages extraTransition unnamedState unnamedTransition fractionChain fractionStates fractionProject fractionProjectController fractionDiagramController |
	abortMessages := OrderedCollection new.
	(UIManager default stub abort: Any) will: [ :message | abortMessages add: message ].
	[
		simulator input text: '3'.
		extraTransition := OPMcTransition from: stateAlpha to: stateGamma named: '0.5'.
		markovChain add: extraTransition.
		self deny: simulator canStartSimulation description: 'Outgoing probabilities summing above 1.0 must fail preconditions'.
		self assert: abortMessages size equals: 1.
		self assert: (abortMessages last includesSubstring: '1.5') description: 'Abort message must report actual outgoing sum'.

		markovChain remove: extraTransition.
		extraTransition := OPMcTransition from: stateGamma to: stateAlpha named: '0.4'.
		markovChain add: extraTransition.
		self deny: simulator canStartSimulation description: 'Outgoing probabilities summing below 1.0 must fail preconditions'.
		self assert: abortMessages size equals: 2.
		self
			assert: (abortMessages last includesSubstring: '0.4')
			description: 'Abort message must report actual outgoing sum below 1.0'.

		markovChain remove: extraTransition.
		unnamedState := OPMcState new
			                name: nil;
			                yourself.
		unnamedTransition := OPMcTransition from: unnamedState to: stateAlpha named: '0.4'.
		markovChain
			add: unnamedState;
			add: unnamedTransition.
		self deny: simulator canStartSimulation description: 'Unnamed state with invalid outgoing sum must fail preconditions'.
		self assert: abortMessages size equals: 3.
		self
			assert: (abortMessages last includesSubstring: 'unnamed')
			description: 'Abort message for unnamed state must use unnamed fallback'.

		fractionChain := OPMc named: 'Uniform Fraction Chain'.
		fractionStates := #( 's1' 's2' 's3' ) collect: [ :eachName | OPMcState named: eachName ].
		fractionChain addAll: fractionStates.
		fractionChain addAll: (fractionStates flatCollect: [ :sourceState |
				 fractionStates collect: [ :targetState | OPMcTransition from: sourceState to: targetState named: '1/3' ] ]).
		fractionProject := OPProject named: 'Fraction MC Project'.
		fractionProject addModel: fractionChain.
		fractionProjectController := OPProjectController forProject: fractionProject.
		fractionDiagramController := OPMcController new.
		fractionProjectController addDiagramController: fractionDiagramController.
		fractionDiagramController model: fractionChain.
		simulator diagramController: fractionDiagramController.
		self assert: simulator canStartSimulation description: 'Uniform fraction transitions summing to 1.0 must pass preconditions' ]
		ensure: [ UIManager default recoverFromGHMutation ]
]

{ #category : 'tests' }
OPMcSimulatorTest >> testIdleGuardsDelaySelectionReopenAndResetWhileStarted [

	| unattachedSimulator openedSimulator stateTable |
	"Idle action guards and queued stepForward ticks must remain harmless no-ops"
	simulator backAction.
	simulator nextAction.
	simulator runAction.
	simulator runSynchronously.
	simulator stepForward.
	self deny: simulator stopButton isEnabled description: 'Idle simulator must remain stopped'.

	simulator delayInMilliseconds: 250.
	self assert: simulator playbackRunner delay equals: 250.
	self assert: simulator delayDropList selectedItem value equals: 250.
	simulator delayInMilliseconds: 75.
	self assert: simulator playbackRunner delay equals: 75.

	unattachedSimulator := OPMcSimulator new.
	self assert: unattachedSimulator diagramTheme equals: OPDiagramTheme current.

	"Reset while started stops cleanly, verifies Enterings column evaluation, and clears table"
	simulator input text: '2'.
	simulator startAction.
	simulator runSynchronously.
	stateTable := simulator instVarNamed: #stateTable.
	self assert: (stateTable columns second evaluation value: stateAlpha) equals: 1.
	self assert: (stateTable columns second evaluation value: stateBeta) equals: 1.
	simulator runAction.
	simulator resetAction.
	self deny: simulator stopButton isEnabled description: 'Reset while started must stop simulation cleanly'.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 0.
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 0.
	self assert: (stateTable columns second evaluation value: stateBeta) equals: 0.

	openedSimulator := OPMcSimulator newApplication: OPApplication current.
	openedSimulator diagramController: diagramController.
	[
		openedSimulator open.
		self assert: openedSimulator isOpen description: 'MC simulator must report open after first open'.
		openedSimulator open.
		self assert: openedSimulator isOpen description: 'Re-calling open on already open MC simulator must keep it open' ] ensure: [
		openedSimulator close ]
]

{ #category : 'tests' }
OPMcSimulatorTest >> testModelChangesMarkStartedSimulatorStaleAndUpdateWindowTitle [

	| otherChain otherViewModel modelViewModel alphaShape nonModelCommand |
	otherChain := OPMc named: 'Other Chain'.
	project addModel: otherChain.
	otherViewModel := projectController viewModelRegistry viewModelFor: otherChain.
	modelViewModel := projectController viewModelRegistry viewModelFor: markovChain.
	alphaShape := diagramController roassalShapeForModel: stateAlpha.

	simulator diagramController: diagramController.
	window title: simulator simulationWindowTitle.

	projectController undoManager execute: (OPPropertyChangeCommand
			 viewModel: modelViewModel
			 selector: #name:
			 oldValue: 'Simulator Test Chain'
			 newValue: 'Renamed Chain').
	self assert: window title equals: 'Markov Chain Simulation — Renamed Chain'.
	self deny: simulator isStale description: 'Idle simulator must not become stale on model edits'.

	simulator input text: '2'.
	simulator startAction.
	simulator nextAction.

	nonModelCommand := Mock new.
	(nonModelCommand stub affectsRootModel: Any) willReturn: false.
	nonModelCommand stub execute willReturn: nil.
	projectController undoManager execute: nonModelCommand.
	projectController undoManager execute: (OPPropertyChangeCommand
			 viewModel: otherViewModel
			 selector: #name:
			 oldValue: 'Other Chain'
			 newValue: 'Changed Other').
	self deny: simulator isStale description: 'Layout and unrelated model edits must not mark MC simulator stale'.

	projectController undoManager execute: (OPPropertyChangeCommand
			 viewModel: modelViewModel
			 selector: #name:
			 oldValue: 'Renamed Chain'
			 newValue: 'Edited Chain').
	self assert: simulator isStale description: 'Root model edit while started must mark MC simulator stale'.
	self assert: window title equals: 'Markov Chain Simulation — Edited Chain'.
	self assert: alphaShape borderColor equals: simulator diagramTheme inkColor.
	self deny: simulator nextButton isEnabled description: 'Next must be disabled while stale'.
	self deny: simulator backButton isEnabled description: 'Back must be disabled while stale'.
	self deny: simulator runButton isEnabled description: 'Play must be disabled while stale'.
	self assert: simulator stopButton isEnabled description: 'Stop must stay enabled while stale'.
	self assert: simulator restartButton isEnabled description: 'Restart must be available while stale'.

	simulator restartButton click.
	self deny: simulator isStale description: 'Restart must clear stale state'.
	self assert: alphaShape borderColor equals: simulator diagramTheme warningColor.

	markovChain announce: (OPModelContentReplaced model: markovChain).
	self assert: simulator isStale description: 'Direct model replacement must mark started MC simulator stale'.
	simulator stopButton click.
	self deny: simulator isStale description: 'Stop must clear stale state'.
	self assert: simulator input isEnabled description: 'Stop must re-enable input field'
]

{ #category : 'tests' }
OPMcSimulatorTest >> testOpenOnSharesSingleSlotBetweenRandomAndPredictedAndClosesOnEditorClosed [

	| workbenchAnnouncer matchingEditor otherEditor randomSimulator secondRandom predictedSimulator alphaShape |
	workbenchAnnouncer := Announcer new.
	matchingEditor := Mock new.
	matchingEditor stub application willReturn: OPApplication current.
	otherEditor := Object new.
	diagramController
		editor: matchingEditor;
		workbenchAnnouncer: workbenchAnnouncer.
	alphaShape := diagramController roassalShapeForModel: stateAlpha.

	randomSimulator := OPMcSimulator openOn: diagramController.
	predictedSimulator := nil.
	[
		secondRandom := OPMcSimulator openOn: diagramController.
		self assert: secondRandom identicalTo: randomSimulator.
		self assert: randomSimulator isOpen description: 'Random simulator must report open'.
		self assert: randomSimulator window title equals: 'Markov Chain Simulation — Simulator Test Chain'.

		randomSimulator input text: '2'.
		randomSimulator startAction.
		self assert: alphaShape borderColor equals: randomSimulator diagramTheme warningColor.

		predictedSimulator := OPMcPredictedSimulation openOn: diagramController.
		self deny: randomSimulator isOpen description: 'Opening predicted simulation must close existing random simulator'.
		self assert: predictedSimulator isOpen description: 'Predicted simulation must open in shared slot'.
		self assert: predictedSimulator window title equals: 'Predicted Markov Chain Simulation — Simulator Test Chain'.
		self assert: alphaShape borderColor equals: predictedSimulator diagramTheme inkColor.

		workbenchAnnouncer announce: (OPEditorClosed new
				 editor: otherEditor;
				 yourself).
		self assert: predictedSimulator isOpen description: 'Closing an unrelated editor must keep simulator open'.

		workbenchAnnouncer announce: (OPEditorClosed new
				 editor: matchingEditor;
				 yourself).
		self deny: predictedSimulator isOpen description: 'Closing owning editor must close Markov Chain simulator'.
		self assert: (OPSimulationRegistry default guiFor: diagramController ifAbsent: [ nil ]) identicalTo: nil ] ensure: [
			randomSimulator close.
			predictedSimulator ifNotNil: [ predictedSimulator close ].
			OPSimulationRegistry default closeAll ]
]

{ #category : 'tests' }
OPMcSimulatorTest >> testPlayPauseToggleStepDelayAndPreconditionsValidation [

	| waitingSemaphore completedSemaphore abortMessages emptyChain emptyProject emptyProjectController emptyDiagramController |
	simulator diagramController: diagramController.
	simulator uiDispatcher: [ :aBlock | aBlock value ].

	self assert: simulator delayDropList selectedItem value equals: 100.
	simulator delayDropList selectItem: (simulator delayDropList items detect: [ :each | each value = 500 ]).
	self assert: simulator playbackRunner delay equals: 500.

	abortMessages := OrderedCollection new.
	(UIManager default stub abort: Any) will: [ :message | abortMessages add: message ].
	[
		simulator input text: 'abc'.
		self deny: simulator canStartSimulation description: 'Non-integer steps must fail preconditions'.
		simulator input text: '0'.
		self deny: simulator canStartSimulation description: 'Zero steps must fail preconditions'.

		emptyChain := OPMc named: 'Empty Chain'.
		emptyProject := OPProject named: 'Empty MC Project'.
		emptyProject addModel: emptyChain.
		emptyProjectController := OPProjectController forProject: emptyProject.
		emptyDiagramController := OPMcController new.
		emptyProjectController addDiagramController: emptyDiagramController.
		emptyDiagramController model: emptyChain.
		simulator diagramController: emptyDiagramController.
		simulator input text: '2'.
		self deny: simulator canStartSimulation description: 'Chain with no states must fail preconditions' ] ensure: [
		UIManager default recoverFromGHMutation ].
	self assert: abortMessages size equals: 3.

	simulator diagramController: diagramController.
	simulator input text: '3'.
	simulator startButton click.
	self assert: simulator runButton label equals: 'Play'.

	waitingSemaphore := Semaphore new.
	simulator playbackRunner stepCycleWaiter: [ :elapsedMs :delayMs :waitSemaphore |
			waitingSemaphore signal.
			waitSemaphore waitTimeoutMilliseconds: 5000 ].
	simulator runButton click.
	self deny: (waitingSemaphore waitTimeoutSeconds: 2) description: 'Play must start background playback'.
	self assert: simulator runButton label equals: 'Pause'.
	self deny: simulator nextButton isEnabled description: 'Next must be disabled while playing'.
	self deny: simulator backButton isEnabled description: 'Back must be disabled while playing'.

	simulator runButton click.
	self deny: simulator playbackRunner isRunning description: 'Pause must stop playback immediately'.
	self assert: simulator runButton label equals: 'Play'.
	self assert: simulator nextButton isEnabled description: 'Pause must re-enable Next'.

	completedSemaphore := Semaphore new.
	simulator playbackRunner
		stepCycleWaiter: [ :elapsedMs :delayMs :waitSemaphore |  ];
		onStopped: [ :delayMs :maxSteps |
				simulator handlePlaybackStopped.
				completedSemaphore signal ].
	simulator runButton click.
	self deny: (completedSemaphore waitTimeoutSeconds: 2) description: 'Resuming Play must run to completion'.
	self assert: simulator runButton label equals: 'Play'.
	self deny: simulator runButton isEnabled description: 'Play must be disabled after completion'.
	self assert: (simulator recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 1.
	self assert: (simulator recognizer activationsOf: stateGamma) equals: 1
]

{ #category : 'tests' }
OPMcSimulatorTest >> testPresenterAccessorsAndInputTogglesStartButton [

	self assert: simulator inputLabel label equals: 'Steps'.
	self assert: simulator startButton label equals: 'Start'.
	self assert: simulator stopButton label equals: 'Stop'.
	self assert: simulator resetButton label equals: 'Reset'.
	self assert: simulator backButton label equals: 'Back'.
	self assert: simulator nextButton label equals: 'Next'.
	self assert: simulator runButton label equals: 'Play'.
	self assert: simulator restartButton label equals: 'Restart'.
	self assert: simulator staleLabel label equals: 'Model changed — restart or stop to continue'.
	self assert: simulator delayDropList selectedItem value equals: 100.
	self deny: simulator startButton isEnabled description: 'Start button must be disabled while input is empty'.

	simulator input text: '2'.
	self assert: simulator startButton isEnabled description: 'Non-empty input must enable startButton'.

	simulator input text: ''.
	self deny: simulator startButton isEnabled description: 'Clearing input must disable startButton again'
]

{ #category : 'tests' }
OPMcSimulatorTest >> testResetButtonEnabledWhileStartedFailureReasonDisplayAndNilStateNameSorting [

	| firstUnnamedState secondUnnamedState stateTable |
	simulator input text: '4'.
	simulator startButton click.
	self assert: simulator resetButton isEnabled description: 'Reset button must remain enabled while simulation is started'.

	simulator runSynchronously.
	self
		assert: (simulator failureMessage includesSubstring: 'no outgoing transitions')
		description: 'Hitting a dead-end state must display an inline failure message explaining why'.
	self assert: simulator failureLabel label equals: simulator failureMessage.

	simulator backButton click.
	self assertEmpty: simulator failureMessage.
	self assertEmpty: simulator failureLabel label.

	simulator resetButton click.
	self deny: simulator stopButton isEnabled description: 'Clicking Reset while started must stop simulation'.
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 0.

	firstUnnamedState := OPMcState new
		                     name: nil;
		                     yourself.
	secondUnnamedState := OPMcState new
		                      name: nil;
		                      yourself.
	markovChain
		add: firstUnnamedState;
		add: secondUnnamedState;
		add: (OPMcTransition from: stateGamma to: firstUnnamedState named: '1.0');
		add: (OPMcTransition from: firstUnnamedState to: secondUnnamedState named: '1.0').
	simulator input text: '5'.
	simulator startButton click.
	simulator runSynchronously.
	simulator listOfStates.
	stateTable := simulator instVarNamed: #stateTable.
	self
		assert: (stateTable items includes: firstUnnamedState)
		description: 'States table must handle states with nil name without crashing'.
	self
		assert: (stateTable items includes: secondUnnamedState)
		description: 'States table must sort multiple nil-named states without crashing'.
	self assert: (stateTable columns first evaluation value: firstUnnamedState) equals: ''
]

{ #category : 'tests' }
OPMcSimulatorTest >> testSteppingBackToEmptyDisablesBackButtonAndResetClearsState [

	simulator input text: '3'.

	simulator startButton click.
	self deny: simulator backButton isEnabled description: 'Back button must stay disabled right after start'.
	self assert: simulator nextButton isEnabled description: 'Next button must be enabled after start'.

	simulator nextButton click.
	self assert: simulator backButton isEnabled description: 'Back button must be enabled after stepping forward'.

	simulator backButton click.
	self deny: simulator backButton isEnabled description: 'Back button must disable when consumed stack becomes empty'.
	self assert: simulator nextButton isEnabled description: 'Next button must remain enabled after stepping back'.
	self assert: simulator runButton isEnabled description: 'Play button must remain enabled after stepping back'.

	3 timesRepeat: [ simulator nextButton click ].
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 1.

	simulator stopButton click.
	self assert: simulator resetButton isEnabled description: 'Stop must enable resetButton'.
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 1.

	simulator resetButton click.
	self assert: (simulator recognizer activationsOf: stateBeta) equals: 0
]

{ #category : 'tests' }
OPMcSimulatorTest >> testTerminalBoxMorphDarkThemeColorScheme [

	| lightTheme darkTheme darkBlueTheme boxMorph darkBlueDiagramTheme |
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.
	darkBlueTheme := DarkBlueTheme new.
	{
		lightTheme.
		darkTheme.
		darkBlueTheme } do: [ :uiTheme |
			| expectedTheme |
			expectedTheme := OPDiagramTheme forUITheme: uiTheme.
			boxMorph := OPMcTerminalBoxMorph new.
			boxMorph stub theme willReturn: uiTheme.
			boxMorph initializeColorScheme.
			self assert: boxMorph defaultBorderColor equals: expectedTheme inkColor.

			boxMorph normal.
			self assert: boxMorph color equals: uiTheme windowColor.
			self assert: boxMorph borderColor equals: expectedTheme inkColor.

			boxMorph processed.
			self assert: boxMorph color equals: (expectedTheme adaptFillColor: Color paleOrange).
			self assert: boxMorph borderColor equals: expectedTheme warningColor.
			self
				assert: (expectedTheme contrastRatioBetween: uiTheme textColor and: boxMorph color) >= 4.5
				description: 'Processed terminal box must preserve WCAG AA text contrast'.

			boxMorph failure.
			self assert: boxMorph color equals: (expectedTheme adaptFillColor: Color paleRed).
			self assert: boxMorph borderColor equals: expectedTheme errorColor.
			self
				assert: (expectedTheme contrastRatioBetween: uiTheme textColor and: boxMorph color) >= 4.5
				description: 'Failure terminal box must preserve WCAG AA text contrast'.

			boxMorph success.
			self assert: boxMorph color equals: (expectedTheme adaptFillColor: Color paleGreen).
			self assert: boxMorph borderColor equals: expectedTheme successColor.
			self
				assert: (expectedTheme contrastRatioBetween: uiTheme textColor and: boxMorph color) >= 4.5
				description: 'Success terminal box must preserve WCAG AA text contrast' ].

	boxMorph := OPMcTerminalBoxMorph new.
	boxMorph stub theme willReturn: lightTheme.
	boxMorph initializeColorScheme.
	boxMorph success.
	boxMorph stub theme willReturn: darkBlueTheme.
	boxMorph themeChanged.
	darkBlueDiagramTheme := OPDiagramTheme forUITheme: darkBlueTheme.
	self assert: boxMorph color equals: (darkBlueDiagramTheme adaptFillColor: Color paleGreen).
	self assert: boxMorph borderColor equals: darkBlueDiagramTheme successColor
]

{ #category : 'tests' }
OPMcSimulatorTest >> testWatchRecognizerHighlightsFailureRedAndDisablesRunControls [

	| gammaShape |
	simulator input text: '2'.
	simulator startButton click.
	simulator recognizer input: '2' startingAt: stateGamma for: '0'.

	simulator nextButton click.
	gammaShape := diagramController roassalShapeForModel: stateGamma.
	self assert: gammaShape borderColor equals: simulator diagramTheme errorColor.
	self deny: simulator nextButton isEnabled description: 'Failure must disable nextButton'.
	self assert: simulator backButton isEnabled description: 'Failure must enable backButton'.
	self deny: simulator runButton isEnabled description: 'Failure must disable Play button'
]
