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
		'runButton',
		'stateTable',
		'highlighter',
		'delayLabel',
		'delayDropList',
		'staleLabel',
		'restartButton',
		'playbackRunner',
		'diagramWatcher',
		'uiDispatcher',
		'isStarted',
		'isStale',
		'failureLabel',
		'failureMessage'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'instance creation' }
OPMcSimulator class >> openOn: aDiagramController [

	| simulator |
	simulator := OPSimulationRegistry default
		             guiFor: aDiagramController
		             ofClass: self
		             ifAbsentPut: [ self new openOn: aDiagramController ].
	simulator activate.
	^ simulator
]

{ #category : 'windows' }
OPMcSimulator >> activate [

	self withWindowDo: [ :activeWindow | activeWindow window ifNotNil: [ :morph | morph activate ] ]
]

{ #category : 'actions' }
OPMcSimulator >> backAction [

	(isStarted and: [ isStale not ]) ifFalse: [ ^ self ].
	playbackRunner stop.
	self updateFailureMessage: ''.
	self stepRecognizerBack.
	self listOfStates.
	self updateButtonStates
]

{ #category : 'actions' }
OPMcSimulator >> backButton [
	^ backButton
]

{ #category : 'layout' }
OPMcSimulator >> buildLayout [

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
		add: 'List of States' expand: false;
		add: self statesTableLayout.
	^ boxLayout
]

{ #category : 'private' }
OPMcSimulator >> canStartSimulation [

	| trimmed |
	diagramController model states detect: #isNormal ifNone: [
			UIManager default abort: 'No states have been defined.'.
			^ false ].
	trimmed := self inputData asString trimBoth.
	(trimmed isEmpty or: [ (trimmed allSatisfy: [ :eachChar | eachChar isDigit ]) not or: [ trimmed asInteger <= 0 ] ]) ifTrue: [
			UIManager default abort: 'Steps must be a positive integer.'.
			^ false ].
	diagramController model transitions
		detect: [ :eachTransition | (OPMcRecognizer parseProbabilityFrom: eachTransition name) isNil ]
		ifFound: [ :invalidTransition |
				UIManager default abort: (self invalidTransitionProbabilityMessageFor: invalidTransition).
				^ false ].
	diagramController model states
		detect: [ :eachState |
				eachState outgoing isNotEmpty and: [
						| outgoingSum |
						outgoingSum := eachState outgoing sum: [ :eachTransition | OPMcRecognizer parseProbabilityFrom: eachTransition name ].
						(outgoingSum - 1.0) abs > OPMcRecognizer probabilitySumTolerance ] ]
		ifFound: [ :invalidState |
				UIManager default abort: (self invalidOutgoingProbabilitySumMessageFor: invalidState).
				^ false ].
	^ true
]

{ #category : 'private' }
OPMcSimulator >> clearExtraResetState [
	"Hook for subclasses resetting additional widgets on resetAction."

	
]

{ #category : 'private' }
OPMcSimulator >> clearHighlights [

	highlighter ifNotNil: [ :activeHighlighter | activeHighlighter clearAll ]
]

{ #category : 'windows' }
OPMcSimulator >> close [

	self withWindowDo: [ :activeWindow | activeWindow isOpen ifTrue: [ activeWindow close ] ]
]

{ #category : 'updating' }
OPMcSimulator >> closed [

	OPDiagramTheme announcer unsubscribe: self.
	OPSimulationRegistry default unregister: self.
	playbackRunner stop.
	self stopRecognizer.
	recognizer unsubscribe: self.
	diagramWatcher stop.
	self clearHighlights.
	isStarted := false.
	isStale := false.
	self updateFailureMessage: ''.
	diagramController := nil.
	highlighter := nil
]

{ #category : 'initialization' }
OPMcSimulator >> connectPresenters [

	super connectPresenters.
	inputLabel label: 'Steps'.
	input whenTextChangedDo: [ :text | self updateButtonStates ].
	delayLabel label: 'Step delay:'.
	delayDropList
		display: [ :eachOption | eachOption key ];
		items: self delayOptions;
		whenSelectedItemChangedDo: [ :selectedOption | selectedOption ifNotNil: [ playbackRunner delay: selectedOption value ] ].
	delayDropList selectItem: (delayDropList items detect: [ :each | each value = playbackRunner delay ]).
	staleLabel label: 'Model changed — restart or stop to continue'.
	restartButton
		label: 'Restart';
		iconName: #smallUpdate;
		help: 'Restart simulation from current model';
		action: [ self restartAction ].
	startButton
		label: 'Start';
		iconName: #glamorousThrough;
		action: [ self startAction ].
	stopButton
		label: 'Stop';
		iconName: #stop;
		action: [ self stopAction ].
	resetButton
		label: 'Reset';
		iconName: #smallUpdate;
		action: [ self resetAction ].
	backButton
		label: 'Back';
		iconName: #back;
		action: [ self backAction ].
	nextButton
		label: 'Next';
		iconName: #forward;
		action: [ self nextAction ].
	runButton action: [ self runAction ].
	stateTable
		addColumn: (SpStringTableColumn title: 'States' evaluated: [ :eachState | eachState name ifNil: [ '' ] ]);
		addColumn: (SpStringTableColumn title: 'Enterings' evaluated: [ :eachState | recognizer activationsOf: eachState ]).
	self updateButtonStates
]

{ #category : 'layout' }
OPMcSimulator >> controlButtonsRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: startButton;
		  add: stopButton;
		  add: resetButton;
		  yourself
]

{ #category : 'accessing' }
OPMcSimulator >> delayDropList [

	^ delayDropList
]

{ #category : 'accessing' }
OPMcSimulator >> delayInMilliseconds: anIntegerMilliseconds [

	playbackRunner delay: anIntegerMilliseconds.
	delayDropList items
		detect: [ :each | each value = anIntegerMilliseconds ]
		ifFound: [ :matchingOption | delayDropList selectItem: matchingOption ]
]

{ #category : 'accessing' }
OPMcSimulator >> delayOptions [

	^ {
		  ('0.1 s' -> 100).
		  ('0.25 s' -> 250).
		  ('0.5 s' -> 500).
		  ('1 s' -> 1000).
		  ('2 s' -> 2000).
		  ('5 s' -> 5000) }
]

{ #category : 'accessing' }
OPMcSimulator >> diagramController: aDiagramController [

	diagramController := aDiagramController.
	highlighter := nil.
	diagramWatcher diagramController: aDiagramController.
	diagramController ifNotNil: [ diagramWatcher start ].
	self updateWindowTitle
]

{ #category : 'accessing' }
OPMcSimulator >> diagramTheme [

	^ diagramController
		  ifNil: [ OPDiagramTheme current ]
		  ifNotNil: [ :controller |
		  controller diagramElement ifExists: [ :diagram | diagram diagramTheme ] else: [ OPDiagramTheme current ] ]
]

{ #category : 'private' }
OPMcSimulator >> dispatchToUI: aBlock [

	uiDispatcher value: aBlock
]

{ #category : 'accessing' }
OPMcSimulator >> failureLabel [

	^ failureLabel
]

{ #category : 'accessing' }
OPMcSimulator >> failureMessage [

	^ failureMessage
]

{ #category : 'updating' }
OPMcSimulator >> handleExternalModelChange [

	self updateWindowTitle.
	isStarted ifFalse: [ ^ self ].
	playbackRunner stop.
	self stopRecognizer.
	self clearHighlights.
	self updateFailureMessage: ''.
	self updateStaleState: true
]

{ #category : 'updating' }
OPMcSimulator >> handlePlaybackStarted [

	self updateButtonStates
]

{ #category : 'updating' }
OPMcSimulator >> handlePlaybackStopped [

	self updateButtonStates
]

{ #category : 'private' }
OPMcSimulator >> handleRecognizerFailure: aRecognizer [
	"Hook for subclasses reacting to recognizer failure."

	
]

{ #category : 'accessing' }
OPMcSimulator >> highlighter [

	^ highlighter ifNil: [
			  highlighter := OPDiagramHighlighter
				                 on: diagramController
				                 layer: #simulationState
				                 priority: OPDiagramHighlighter simulationStatePriority ]
]

{ #category : 'initialization' }
OPMcSimulator >> initialize [

	recognizer := OPMcRecognizer new.
	isStarted := false.
	isStale := false.
	failureMessage := ''.
	uiDispatcher := [ :aBlock | UIManager default defer: aBlock ].
	playbackRunner := OPSimulationPlaybackRunner new
		                  delay: 100;
		                  stepDispatcher: [ :aBlock | self dispatchToUI: aBlock ];
		                  canContinue: [ isStarted and: [ isStale not and: [ recognizer canContinue ] ] ];
		                  onStep: [ self stepForward ];
		                  onStarted: [ :delayMs :maxSteps | self handlePlaybackStarted ];
		                  onStopped: [ :delayMs :maxSteps | self handlePlaybackStopped ];
		                  yourself.
	diagramWatcher := OPSimulationDiagramWatcher new
		                  onModelChanged: [ self handleExternalModelChange ];
		                  onEditorClosed: [ self close ];
		                  yourself.
	self watchRecognizer: recognizer.
	super initialize
]

{ #category : 'initialization' }
OPMcSimulator >> initializePresenters [

	inputLabel := self newLabel.
	input := self newTextInput.
	delayLabel := self newLabel.
	delayDropList := self newDropList.
	startButton := self newButton.
	stopButton := self newButton.
	resetButton := self newButton.
	backButton := self newButton.
	nextButton := self newButton.
	runButton := self newButton.
	staleLabel := self newLabel.
	restartButton := self newButton.
	failureLabel := self newLabel.
	stateTable := self newTable.
	self refreshLayout
]

{ #category : 'initialization' }
OPMcSimulator >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	aWindow
		initialExtent: 440 @ 400;
		title: self simulationWindowTitle;
		whenClosedDo: [ self closed ]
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

	^ { input }
]

{ #category : 'layout' }
OPMcSimulator >> inputRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: inputLabel width: 45;
		  add: input;
		  add: delayLabel width: 70;
		  add: delayDropList width: 75;
		  yourself
]

{ #category : 'private' }
OPMcSimulator >> invalidOutgoingProbabilitySumMessageFor: aState [

	| stateName outgoingSum |
	stateName := aState name ifNil: [ '' ] ifNotNil: [ :name | name asString ].
	outgoingSum := aState outgoing sum: [ :eachTransition | OPMcRecognizer parseProbabilityFrom: eachTransition name ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: 'Outgoing probabilities from state '''.
			  stream nextPutAll: (stateName ifEmpty: [ 'unnamed' ]).
			  stream nextPutAll: ''' sum to '.
			  stream print: (outgoingSum round: 4).
			  stream nextPutAll: ' (expected 1.0).' ]
]

{ #category : 'private' }
OPMcSimulator >> invalidTransitionProbabilityMessageFor: aTransition [

	| sourceName targetName rawProbability |
	sourceName := (aTransition source ifNotNil: [ :sourceState | sourceState name ]) ifNil: [ '' ].
	targetName := (aTransition target ifNotNil: [ :targetState | targetState name ]) ifNil: [ '' ].
	rawProbability := aTransition name ifNil: [ '' ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: 'Transition from '''.
			  stream nextPutAll: (sourceName ifEmpty: [ 'unnamed' ]).
			  stream nextPutAll: ''' to '''.
			  stream nextPutAll: (targetName ifEmpty: [ 'unnamed' ]).
			  stream nextPutAll: ''' has invalid probability '''.
			  stream nextPutAll: rawProbability asString.
			  stream nextPutAll: ''' (expected a non-negative number).' ]
]

{ #category : 'testing' }
OPMcSimulator >> isOpen [

	^ self hasWindow and: [ self window isOpen ]
]

{ #category : 'testing' }
OPMcSimulator >> isStale [

	^ isStale
]

{ #category : 'actions' }
OPMcSimulator >> listOfStates [

	stateTable
		items: recognizer allStates;
		sortingBlock: [ :firstState :secondState | (firstState name ifNil: [ '' ]) <= (secondState name ifNil: [ '' ]) ]
]

{ #category : 'layout' }
OPMcSimulator >> navigationRowLayout [

	^ SpBoxLayout newLeftToRight
		  add: backButton;
		  add: nextButton;
		  add: runButton;
		  add: SpNullPresenter new;
		  yourself
]

{ #category : 'actions' }
OPMcSimulator >> nextAction [

	(isStarted and: [ isStale not and: [ playbackRunner isRunning not ] ]) ifFalse: [ ^ self ].
	self stepForward
]

{ #category : 'actions' }
OPMcSimulator >> nextButton [
	^ nextButton
]

{ #category : 'showing' }
OPMcSimulator >> open [

	self isOpen ifTrue: [ ^ self takeKeyboardFocus ].
	super open
]

{ #category : 'windows' }
OPMcSimulator >> openOn: aDiagramController [

	self diagramController: aDiagramController.
	aDiagramController editor ifNotNil: [ :editor | self application: editor application ].
	self open
]

{ #category : 'accessing' }
OPMcSimulator >> playbackRunner [

	^ playbackRunner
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
	restartButton icon: (self iconNamed: #smallUpdate).
	backButton icon: (self iconNamed: #back).
	nextButton icon: (self iconNamed: #forward).
	self updatePlayPauseButton
]

{ #category : 'layout' }
OPMcSimulator >> refreshLayout [

	self layout: self buildLayout
]

{ #category : 'updating' }
OPMcSimulator >> refreshTheme [

	self refreshButtonIcons.
	highlighter ifNotNil: [ :activeHighlighter | activeHighlighter refreshAfterThemeChange ]
]

{ #category : 'actions' }
OPMcSimulator >> resetAction [

	playbackRunner stop.
	self clearHighlights.
	self updateStaleState: false.
	self updateFailureMessage: ''.
	isStarted ifTrue: [
			self stopRecognizer.
			isStarted := false ].
	self resetStateEntries.
	stateTable items: #(  ).
	self clearExtraResetState.
	self updateButtonStates
]

{ #category : 'actions' }
OPMcSimulator >> resetButton [
	^ resetButton
]

{ #category : 'actions' }
OPMcSimulator >> resetStateEntries [

	recognizer resetActivations
]

{ #category : 'actions' }
OPMcSimulator >> restartAction [

	self startAction
]

{ #category : 'accessing' }
OPMcSimulator >> restartButton [

	^ restartButton
]

{ #category : 'actions' }
OPMcSimulator >> runAction [

	(isStarted and: [ isStale not ]) ifFalse: [ ^ self ].
	playbackRunner isRunning ifTrue: [
			playbackRunner stop.
			^ self ].
	recognizer canContinue ifFalse: [
			self updateButtonStates.
			^ self ].
	playbackRunner start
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
OPMcSimulator >> runSynchronously [

	(isStarted and: [ isStale not ]) ifFalse: [ ^ self ].
	playbackRunner stop.
	self runRecognizerToEnd.
	self listOfStates.
	self updateButtonStates
]

{ #category : 'private' }
OPMcSimulator >> simulationTitlePrefix [

	^ 'Markov Chain Simulation'
]

{ #category : 'private' }
OPMcSimulator >> simulationWindowTitle [

	| modelName |
	modelName := diagramController ifNotNil: [ :controller | controller model ifNotNil: [ :model | model name ] ].
	(modelName isNil or: [ modelName isEmpty ]) ifTrue: [ ^ self simulationTitlePrefix ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: self simulationTitlePrefix.
			  stream nextPutAll: ' — '.
			  stream nextPutAll: modelName ]
]

{ #category : 'layout' }
OPMcSimulator >> staleBannerLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 6;
		  add: staleLabel;
		  add: restartButton width: 90;
		  yourself
]

{ #category : 'accessing' }
OPMcSimulator >> staleLabel [

	^ staleLabel
]

{ #category : 'actions' }
OPMcSimulator >> startAction [

	playbackRunner stop.
	self canStartSimulation ifFalse: [ ^ self ].
	isStarted := true.
	self updateStaleState: false.
	self updateFailureMessage: ''.
	self clearHighlights.
	self resetStateEntries.
	stateTable items: #(  ).
	self startRecognizer.
	self updateButtonStates
]

{ #category : 'actions' }
OPMcSimulator >> startButton [
	^ startButton
]

{ #category : 'private' }
OPMcSimulator >> startRecognizer [

	recognizer input: self inputData asString trimBoth startingAt: (diagramController model states detect: #isNormal) for: '0'
]

{ #category : 'layout' }
OPMcSimulator >> statesTableLayout [

	^ SpBoxLayout newLeftToRight
		  add: stateTable;
		  yourself
]

{ #category : 'private' }
OPMcSimulator >> stepForward [

	(isStarted and: [ isStale not ]) ifFalse: [ ^ self ].
	recognizer resume.
	self stepRecognizerNext.
	self listOfStates.
	self updateButtonStates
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

	playbackRunner stop.
	self stopRecognizer.
	self clearHighlights.
	isStarted := false.
	self updateStaleState: false.
	self updateFailureMessage: ''.
	self updateButtonStates
]

{ #category : 'actions' }
OPMcSimulator >> stopButton [
	^ stopButton
]

{ #category : 'private' }
OPMcSimulator >> stopRecognizer [

	recognizer stop
]

{ #category : 'accessing' }
OPMcSimulator >> uiDispatcher: aBlock [

	uiDispatcher := aBlock
]

{ #category : 'updating' }
OPMcSimulator >> updateButtonStates [

	| isPlaying canInteract |
	isPlaying := playbackRunner isRunning.
	canInteract := isStarted and: [ isStale not ].
	self inputPresenters do: [ :eachPresenter | eachPresenter enabled: isStarted not ].
	startButton enabled: (isStarted not and: [ input text isNotEmpty ]).
	stopButton enabled: isStarted.
	backButton enabled: (canInteract and: [ isPlaying not and: [ recognizer consumed isNotEmpty ] ]).
	nextButton enabled: (canInteract and: [ isPlaying not and: [ recognizer canContinue ] ]).
	runButton enabled: (canInteract and: [ isPlaying or: [ recognizer canContinue ] ]).
	self updatePlayPauseButton
]

{ #category : 'updating' }
OPMcSimulator >> updateFailureMessage: aString [

	failureMessage = aString ifTrue: [ ^ self ].
	failureMessage := aString.
	failureLabel label: failureMessage.
	self refreshLayout
]

{ #category : 'updating' }
OPMcSimulator >> updatePlayPauseButton [

	playbackRunner isRunning
		ifTrue: [
				runButton
					label: 'Pause';
					icon: (self iconNamed: #testYellow);
					help: 'Pause simulation' ]
		ifFalse: [
				runButton
					label: 'Play';
					icon: (self iconNamed: #smallPrintIt);
					help: 'Play simulation continuously' ]
]

{ #category : 'updating' }
OPMcSimulator >> updateStaleState: aBoolean [

	isStale = aBoolean ifTrue: [ ^ self ].
	isStale := aBoolean.
	self
		updateButtonStates;
		refreshLayout
]

{ #category : 'updating' }
OPMcSimulator >> updateWindowTitle [

	self withWindowDo: [ :activeWindow | activeWindow title: self simulationWindowTitle ]
]

{ #category : 'actions' }
OPMcSimulator >> watchRecognizer: aRecognizer [

	aRecognizer
		when: OPMcRecognizerSuccess
		do: [ :ann |
				self highlighter highlightStrokeOfModel: ann place color: [ :theme | theme successColor ].
				self listOfStates.
				self updateButtonStates ]
		for: self.
	aRecognizer
		when: OPMcRecognizerFailure
		do: [ :ann |
				self highlighter highlightStrokeOfModel: ann place color: [ :theme | theme errorColor ].
				self updateFailureMessage: ann reason.
				self listOfStates.
				self handleRecognizerFailure: aRecognizer.
				self updateButtonStates ]
		for: self.
	aRecognizer when: OPMcRecognizerLeave do: [ :ann | self highlighter restoreModel: ann place ] for: self.
	aRecognizer
		when: OPMcRecognizerEnter
		do: [ :ann | self highlighter highlightStrokeOfModel: ann place color: [ :theme | theme warningColor ] ]
		for: self
]
