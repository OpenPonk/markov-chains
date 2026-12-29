"
Unit tests for Markov Chain simulation stepping, backtracking, event announcements, and predicted input recognition.
"
Class {
	#name : 'OPMcRecognizerTest',
	#superclass : 'TestCase',
	#instVars : [
		'markovChain',
		'stateAlpha',
		'stateBeta',
		'stateGamma',
		'transitionAlphaBeta',
		'transitionBetaGamma',
		'recognizer',
		'recordedEvents'
	],
	#category : 'OpenPonk-MarkovChains-Tests-Simulations',
	#package : 'OpenPonk-MarkovChains-Tests',
	#tag : 'Simulations'
}

{ #category : 'running' }
OPMcRecognizerTest >> setUp [

	super setUp.
	markovChain := OPMc named: 'Simulation Chain'.
	stateAlpha := OPMcState named: 'a'.
	stateBeta := OPMcState named: 'b'.
	stateGamma := OPMcState named: 'c'.
	transitionAlphaBeta := OPMcTransition from: stateAlpha to: stateBeta named: '1.0'.
	transitionBetaGamma := OPMcTransition from: stateBeta to: stateGamma named: '1.0'.
	markovChain
		add: stateAlpha;
		add: stateBeta;
		add: stateGamma;
		add: transitionAlphaBeta;
		add: transitionBetaGamma.
	recognizer := OPMcRecognizer new.
	recordedEvents := OrderedCollection new.
	recognizer when: OPMcRecognizerEvent do: [ :event | recordedEvents add: event ] for: self
]

{ #category : 'running' }
OPMcRecognizerTest >> tearDown [

	recognizer ifNotNil: [ recognizer unsubscribe: self ].
	recognizer := nil.
	recordedEvents := nil.
	markovChain := nil.
	stateAlpha := nil.
	stateBeta := nil.
	stateGamma := nil.
	transitionAlphaBeta := nil.
	transitionBetaGamma := nil.
	super tearDown
]

{ #category : 'tests' }
OPMcRecognizerTest >> testActivationCountsAreTrackedInsideRecognizerWithoutMutatingStates [

	| transitionGammaAlpha |
	self assert: (recognizer activationsOf: stateAlpha) equals: 0.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.

	transitionGammaAlpha := OPMcTransition from: stateGamma to: stateAlpha named: '1.0'.
	markovChain add: transitionGammaAlpha.
	recognizer predictedInput: #( 'a' 'b' 'c' 'a' ) startingAt: stateAlpha for: '0'.
	recognizer nextUpToEndPredicted.
	self assert: (recognizer activationsOf: stateAlpha) equals: 2.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.

	recognizer backPredicted.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.

	recognizer stopPredicted.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.

	recognizer resetActivations.
	self assert: (recognizer activationsOf: stateAlpha) equals: 0.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	self assert: (recognizer activationsOf: stateGamma) equals: 0
]

{ #category : 'tests' }
OPMcRecognizerTest >> testAllStatesAndTransitionLookupHelpers [

	| transitionGammaAlpha |
	self assertEmpty: recognizer allStates.

	transitionGammaAlpha := OPMcTransition from: stateGamma to: stateAlpha named: '1.0'.
	markovChain add: transitionGammaAlpha.

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	recognizer nextUpToEndPredicted.
	self assert: recognizer allStates size equals: 3.
	self assertCollection: recognizer allStates hasSameElements: {
			stateAlpha.
			stateBeta.
			stateGamma }.

	recognizer predictedInput: #( 'a' 'b' 'c' 'a' ) startingAt: stateAlpha for: '0'.
	recognizer nextUpToEndPredicted.
	self assert: recognizer allStates size equals: 3.
	self assertCollection: recognizer allStates hasSameElements: {
			stateAlpha.
			stateBeta.
			stateGamma }.

	recognizer predictedInput: #( 'a' 'b' 'c' 'a' 'b' 'c' 'a' ) startingAt: stateAlpha for: '0'.
	recognizer nextUpToEndPredicted.
	self assert: recognizer allStates size equals: 3.
	self assertCollection: recognizer allStates hasSameElements: {
			stateAlpha.
			stateBeta.
			stateGamma }.

	recordedEvents removeAll.
	recognizer beSuccess.
	recognizer beFailure.
	self assert: recordedEvents first class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents second class identicalTo: OPMcRecognizerFailure
]

{ #category : 'tests' }
OPMcRecognizerTest >> testBackAndNextAfterTwoStepsWithSingleTransitionInConsumedBack [

	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	2 timesRepeat: [ recognizer next ].
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer back.
	self assert: recordedEvents last place identicalTo: transitionAlphaBeta.

	recognizer next.
	self assert: recordedEvents last place identicalTo: stateBeta.
	self assert: recognizer consumed size equals: 2
]

{ #category : 'tests' }
OPMcRecognizerTest >> testBackAndResumeNextInRandomSimulation [

	| transitionGammaAlpha |
	transitionGammaAlpha := OPMcTransition from: stateGamma to: stateAlpha named: '1.0'.
	markovChain add: transitionGammaAlpha.
	recognizer input: '4' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	recognizer back.
	self assertEmpty: recordedEvents.

	5 timesRepeat: [ recognizer next ].
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last place identicalTo: transitionGammaAlpha.

	recognizer back.
	self assert: (recognizer activationsOf: stateGamma) equals: 0.
	self assert: recognizer globalCounter equals: 2.
	self assert: recordedEvents last place identicalTo: stateGamma.

	recognizer next.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last place identicalTo: transitionGammaAlpha.

	3 timesRepeat: [ recognizer back ].
	self assert: recordedEvents last place identicalTo: stateBeta.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	self assert: recognizer globalCounter equals: 1.

	recognizer pause.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.

	recognizer resume.
	recognizer next.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.
	self assert: recordedEvents last place identicalTo: transitionBetaGamma
]

{ #category : 'tests' }
OPMcRecognizerTest >> testBackPredictedAndConsumedBackNotEmptyBranches [

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	recognizer backPredicted.
	self assertEmpty: recordedEvents.

	recognizer nextPredicted.
	recognizer backPredicted.
	self assertEmpty: recognizer consumed.
	self assert: recognizer globalCounter equals: 0.

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	3 timesRepeat: [ recognizer nextPredicted ].
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.

	recognizer backPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	self assert: recognizer globalCounter equals: 1.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer backPredicted.
	self assert: recordedEvents last place identicalTo: transitionAlphaBeta.

	recognizer nextPredicted.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer nextPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	2 timesRepeat: [ recognizer nextPredicted ].
	recognizer backPredicted.
	recognizer nextPredicted.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	4 timesRepeat: [ recognizer nextPredicted ].
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	recognizer backPredicted.
	recognizer backPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.
	self assert: recordedEvents last place identicalTo: transitionBetaGamma.

	recognizer predictedInput: #( 'a' 'b' ) startingAt: stateAlpha for: '0'.
	3 timesRepeat: [ recognizer nextPredicted ].
	recognizer backPredicted.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.

	markovChain remove: transitionBetaGamma.
	recognizer predictedInput: #( 'a' 'b' 'z' ) startingAt: stateAlpha for: '0'.
	3 timesRepeat: [ recognizer nextPredicted ].
	recognizer backPredicted.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure
]

{ #category : 'tests' }
OPMcRecognizerTest >> testBackToInitialStateAndNextFromSingleConsumedBack [

	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	recognizer next.
	self assert: recordedEvents last place identicalTo: transitionAlphaBeta.
	self assert: recognizer globalCounter equals: 1.

	recognizer back.
	self assertEmpty: recognizer consumed.
	self assert: recordedEvents last place identicalTo: stateAlpha.
	self assert: recognizer globalCounter equals: 0.
	self assert: (recognizer activationsOf: stateAlpha) equals: 0.

	recognizer next.
	self assert: recordedEvents last place identicalTo: transitionAlphaBeta.
	self assert: recognizer consumed size equals: 1.
	self assert: recognizer globalCounter equals: 1.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1
]

{ #category : 'tests' }
OPMcRecognizerTest >> testConsumedBackNotEmptyAdvancesToTransitionAndCompletes [

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	3 timesRepeat: [ recognizer nextPredicted ].
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.

	2 timesRepeat: [ recognizer backPredicted ].
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	self assert: recognizer globalCounter equals: 1.

	recognizer nextPredicted.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer nextPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.
	self assert: recordedEvents last place identicalTo: transitionBetaGamma.

	recognizer nextPredicted.
	self assert: recordedEvents last place identicalTo: stateGamma.

	recognizer nextPredicted.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma
]

{ #category : 'tests' }
OPMcRecognizerTest >> testFractionProbabilityParsingAndOutgoingSumOverflowFailure [

	| exampleChain overflowState targetState selfLoop overflowTransition invalidTransition |
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/27') closeTo: (1 / 27) asFloat.
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/3') closeTo: (1 / 3) asFloat.
	self assert: (OPMcRecognizer parseProbabilityFrom: '2/5') closeTo: 0.4.
	self assert: (OPMcRecognizer parseProbabilityFrom: '0/5') equals: 0.0.
	self assert: (OPMcRecognizer parseProbabilityFrom: ' 1 / 4 ') closeTo: 0.25.
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/0') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/-2') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '-1/3') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/2/3') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '/3') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '1/') identicalTo: nil.

	exampleChain := OPMcExamples exampleMarkovChain.
	self assert: exampleChain states size equals: 27.
	exampleChain states do: [ :eachState |
			| outgoingSum |
			self assert: eachState outgoing size equals: 27.
			self
				assert: (eachState outgoing allSatisfy: [ :eachTransition | eachTransition name = '1/27' ])
				description: 'Each example transition must use exact fraction 1/27'.
			outgoingSum := eachState outgoing sum: [ :eachTransition | OPMcRecognizer parseProbabilityFrom: eachTransition name ].
			self assert: outgoingSum closeTo: 1.0 ].

	overflowState := OPMcState named: 'over'.
	targetState := OPMcState named: 'dest'.
	selfLoop := OPMcTransition from: overflowState to: overflowState named: '1.0'.
	overflowTransition := OPMcTransition from: overflowState to: targetState named: '0.5'.
	markovChain
		add: overflowState;
		add: targetState;
		add: selfLoop;
		add: overflowTransition.
	recognizer stub nextRandomUnit willReturn: 0.2.
	recognizer input: '3' startingAt: overflowState for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: '1.5')
		description: 'Overflowing probability sum (> 1.0) must fail with actual outgoing sum'.

	markovChain remove: overflowTransition.
	invalidTransition := OPMcTransition from: overflowState to: targetState named: 'bad'.
	markovChain add: invalidTransition.
	recognizer input: '3' startingAt: overflowState for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: 'invalid transition probability')
		description: 'Invalid sibling transition must fail even when an earlier transition matched the random roll'
]

{ #category : 'tests' }
OPMcRecognizerTest >> testGlobalCounterHelpers [

	| counterRecognizer |
	counterRecognizer := OPMcRecognizer new.
	self assert: counterRecognizer globalCounter isNil description: 'Fresh recognizer has nil counter'.

	counterRecognizer incrementGC.
	self assert: counterRecognizer globalCounter equals: 1.
	counterRecognizer incrementGC.
	self assert: counterRecognizer globalCounter equals: 2.
	counterRecognizer decrementGC.
	self assert: counterRecognizer globalCounter equals: 1.
	counterRecognizer decrementGC.
	self assert: counterRecognizer globalCounter equals: 1.

	counterRecognizer := OPMcRecognizer new.
	counterRecognizer incrementGCInclZero.
	self assert: counterRecognizer globalCounter equals: 0.
	counterRecognizer incrementGCInclZero.
	self assert: counterRecognizer globalCounter equals: 1.
	counterRecognizer incrementGCInclZero.
	self assert: counterRecognizer globalCounter equals: 2.
	counterRecognizer decrementGCInclZero.
	self assert: counterRecognizer globalCounter equals: 1.
	counterRecognizer decrementGCInclZero.
	self assert: counterRecognizer globalCounter equals: 0
]

{ #category : 'tests' }
OPMcRecognizerTest >> testInputConfigurationAndReset [

	recognizer input: '' startingAt: stateAlpha.
	self assert: recognizer inputs equals: ''.
	self assert: recognizer globalCounter equals: 0.
	self assert: recognizer inputPosition equals: 0.
	self assert: recognizer inputPositionExclNil equals: 1.
	self assert: recognizer isInputEmpty description: 'Empty input at state should report empty'.
	self assert: recognizer isPathEmpty description: 'Path should be empty before stepping'.
	self assertEmpty: recognizer consumed.
	self assert: recordedEvents size equals: 1.
	self assert: recordedEvents first class identicalTo: OPMcRecognizerEnter.
	self assert: recordedEvents first place identicalTo: stateAlpha.

	recognizer input: '2' startingAt: stateAlpha for: '0'.
	self assert: recognizer inputs equals: '2'.
	self deny: recognizer isInputEmpty description: 'Non-empty input should not report empty'.
	recognizer next.
	self deny: recognizer isInputEmpty description: 'Input emptiness requires current place to be a state'.

	recognizer reset.
	self assert: recognizer isPathEmpty description: 'Reset should clear path'.
	self assertEmpty: recognizer consumed.
	self assert: recognizer globalCounter equals: 0.

	recognizer input: '1' startingAt: stateAlpha for: '0'.
	recognizer next.
	recognizer stop.
	self assert: recognizer isPathEmpty description: 'Stop should clear path'.
	self assertEmpty: recognizer consumed.
	self assert: recognizer globalCounter equals: 0.

	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	self assert: recognizer inputs equals: #( 'a' 'b' 'c' ).
	self assert: recognizer globalCounter equals: 0.
	self assert: recognizer inputPosition equals: 0.
	self assert: recognizer inputPositionExclNil equals: 1.

	recognizer nextPredicted.
	self deny: recognizer isPathEmpty description: 'Path should record visited state'.
	self denyEmpty: recognizer consumed.

	recognizer resetPredicted.
	self assert: recognizer isPathEmpty description: 'Reset predicted should clear path'.
	self assertEmpty: recognizer consumed.
	self assert: recognizer globalCounter equals: 0.

	recognizer nextPredicted.
	recognizer stopPredicted.
	self assert: recognizer isPathEmpty description: 'Stop predicted should clear path'.
	self assertEmpty: recognizer consumed.
	self assert: recognizer globalCounter equals: 0
]

{ #category : 'tests' }
OPMcRecognizerTest >> testNextCompletesWhenConsumedBackNotEmptyReachesStepLimit [

	| transitionGammaAlpha |
	transitionGammaAlpha := OPMcTransition from: stateGamma to: stateAlpha named: '1.0'.
	markovChain add: transitionGammaAlpha.
	recognizer input: '3' startingAt: stateAlpha for: '0'.

	5 timesRepeat: [ recognizer next ].
	self assert: recognizer globalCounter equals: 3.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.

	recognizer back.
	self assert: recognizer globalCounter equals: 2.
	self assert: (recognizer activationsOf: stateGamma) equals: 0.
	recordedEvents removeAll.

	recognizer next.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma
]

{ #category : 'tests' }
OPMcRecognizerTest >> testNextRandomSimulationFailureOnDeadEndAndZeroProbability [

	| impossibleTransition |
	recognizer input: '3' startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents size equals: 1.
	self assert: recordedEvents first class identicalTo: OPMcRecognizerFailure.
	self assert: recordedEvents first place identicalTo: stateGamma.

	impossibleTransition := OPMcTransition from: stateGamma to: stateAlpha named: '-1'.
	markovChain add: impossibleTransition.
	recognizer input: '3' startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents size equals: 1.
	self assert: recordedEvents first class identicalTo: OPMcRecognizerFailure.
	self assert: recordedEvents first place identicalTo: stateGamma
]

{ #category : 'tests' }
OPMcRecognizerTest >> testNextRandomSimulationSuccessAndPauseResume [

	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	recognizer next.
	self assert: recordedEvents size equals: 2.
	self assert: recordedEvents first class identicalTo: OPMcRecognizerLeave.
	self assert: recordedEvents first place identicalTo: stateAlpha.
	self assert: recordedEvents second class identicalTo: OPMcRecognizerEnter.
	self assert: recordedEvents second place identicalTo: transitionAlphaBeta.

	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerEnter.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer pause.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self assert: recordedEvents last place identicalTo: stateBeta.

	recognizer resume.
	recordedEvents removeAll.
	recognizer input: '3' startingAt: stateAlpha for: '0'.
	2 timesRepeat: [ recognizer next ].
	self assert: recordedEvents last place identicalTo: stateBeta.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.

	recognizer next.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: recognizer globalCounter equals: 2.
	self assert: recordedEvents last place identicalTo: transitionBetaGamma.

	recognizer next.
	self assert: recordedEvents last place identicalTo: stateGamma.

	recognizer next.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.

	recordedEvents removeAll.
	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recognizer nextUpToEnd.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.
	self assert: recognizer globalCounter equals: 3.
	self deny: recognizer isPathEmpty description: 'Completed run should populate path'
]

{ #category : 'tests' }
OPMcRecognizerTest >> testPredictedSimulationFailureAndSinkCompletion [

	recognizer predictedInput: #( 'a' 'z' ) startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self assert: recordedEvents last place identicalTo: stateAlpha.

	recognizer predictedInput: #( 'a' ) startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma
]

{ #category : 'tests' }
OPMcRecognizerTest >> testPredictedSimulationSuccessAndCompletion [

	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.

	5 timesRepeat: [ recognizer nextPredicted ].
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	self assert: recognizer globalCounter equals: 3.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.

	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.

	recordedEvents removeAll.
	recognizer inputFinished.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.

	recordedEvents removeAll.
	recognizer predictedInput: #( 'a' 'b' 'c' ) startingAt: stateAlpha for: '0'.
	recognizer nextUpToEndPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.
	self assert: recognizer globalCounter equals: 3
]

{ #category : 'tests' }
OPMcRecognizerTest >> testProbabilitySamplingNeverFiresZeroTransitionAndHandlesSmallProbabilities [

	| zeroTransition oneTransition smallTransition largeTransition stateDelta |
	stateDelta := OPMcState named: 'd'.
	zeroTransition := OPMcTransition from: stateGamma to: stateAlpha named: '0'.
	oneTransition := OPMcTransition from: stateGamma to: stateDelta named: '1.0'.
	markovChain
		add: stateDelta;
		add: zeroTransition;
		add: oneTransition.

	"Zero-probability transition must never fire even at minimum roll 0.0"
	200 timesRepeat: [
			recordedEvents removeAll.
			recognizer input: '2' startingAt: stateGamma for: '0'.
			recognizer next.
			self assert: recordedEvents last place identicalTo: oneTransition ].

	"Small probability < 0.01 after a 0.5 transition must be selectable via continuous sampling"
	markovChain
		remove: zeroTransition;
		remove: oneTransition.
	largeTransition := OPMcTransition from: stateGamma to: stateAlpha named: '0.5'.
	smallTransition := OPMcTransition from: stateGamma to: stateDelta named: '0.005'.
	markovChain
		add: largeTransition;
		add: smallTransition.
	recognizer stub nextRandomUnit willReturn: 0.502.
	recordedEvents removeAll.
	recognizer input: '2' startingAt: stateGamma for: '0'.
	recognizer next.
	self assert: recordedEvents last place identicalTo: smallTransition
]

{ #category : 'tests' }
OPMcRecognizerTest >> testRandomAndPredictedFailuresCarryDiagnosticReasonsAndSurviveInvalidLabels [

	| unlabeledTransition partialTransition unnamedState |
	self assert: (OPMcRecognizerFailure place: stateAlpha) reason equals: ''.
	self assert: (OPMcRecognizer parseProbabilityFrom: nil) identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '0.5abc') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '-0.1') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: 'NaN') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: 'Infinity') identicalTo: nil.
	self assert: (OPMcRecognizer parseProbabilityFrom: '0.25') equals: 0.25.

	"1. Dead-end state reports missing outgoing transitions (including nil-named state)"
	recognizer input: '3' startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: 'no outgoing transitions')
		description: 'Dead-end random failure must explain missing outgoing transitions'.

	unnamedState := OPMcState new
		                name: nil;
		                yourself.
	markovChain add: unnamedState.
	recognizer input: '3' startingAt: unnamedState for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: 'unnamed')
		description: 'Dead-end failure on nil-named state must fall back to unnamed label'.

	"2. Unlabeled / non-numeric transition fails cleanly without NumberParserError"
	unlabeledTransition := OPMcTransition from: stateGamma to: stateAlpha.
	markovChain add: unlabeledTransition.
	recognizer input: '3' startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: 'invalid transition probability')
		description: 'Invalid transition probability failure must report clear diagnostic reason'.

	"3. Incomplete probability sum (< 1.0) reports outgoing sum when roll misses"
	markovChain remove: unlabeledTransition.
	partialTransition := OPMcTransition from: stateGamma to: stateAlpha named: '0.4'.
	markovChain add: partialTransition.
	recognizer stub nextRandomUnit willReturn: 0.8.
	recognizer input: '3' startingAt: stateGamma for: '0'.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: '0.4')
		description: 'Incomplete probability sum failure must report the actual outgoing sum'.

	"4. Predicted mismatch reports missing target state"
	recognizer predictedInput: #( 'a' 'z' ) startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.
	recognizer nextPredicted.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self
		assert: (recordedEvents last reason includesSubstring: 'z')
		description: 'Predicted failure must name the expected target state'
]

{ #category : 'tests' }
OPMcRecognizerTest >> testRandomSimulationCountsInitialStateConsistentlyForSingleAndMultipleSteps [

	| selfLoopGamma |
	selfLoopGamma := OPMcTransition from: stateGamma to: stateGamma named: '1.0'.
	markovChain add: selfLoopGamma.

	recognizer input: '1' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.
	recognizer nextUpToEnd.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateAlpha.
	self assert: recognizer globalCounter equals: 1.
	self assertCollection: recognizer allStates hasSameElements: { stateAlpha }.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 0.
	self assert: (recognizer activationsOf: stateGamma) equals: 0.

	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.
	recognizer nextUpToEnd.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.
	self assert: recognizer globalCounter equals: 3.
	self assertCollection: recognizer allStates hasSameElements: {
			stateAlpha.
			stateBeta.
			stateGamma }.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.

	recognizer input: '4' startingAt: stateAlpha for: '0'.
	recordedEvents removeAll.
	recognizer nextUpToEnd.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerSuccess.
	self assert: recordedEvents last place identicalTo: stateGamma.
	self assert: recognizer globalCounter equals: 4.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 2.

	"Stepping back from completion and forward again must preserve exact activation counts without double-counting"
	recognizer back.
	self assert: recognizer globalCounter equals: 3.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	recognizer back.
	self assert: recognizer globalCounter equals: 3.
	self assert: (recognizer activationsOf: stateGamma) equals: 1.
	recognizer next.
	recognizer next.
	self assert: recognizer globalCounter equals: 4.
	self assert: (recognizer activationsOf: stateAlpha) equals: 1.
	self assert: (recognizer activationsOf: stateBeta) equals: 1.
	self assert: (recognizer activationsOf: stateGamma) equals: 2.

	"Replaying from consumedBack onto a state whose transition fails must stop cleanly with failure"
	recognizer input: '3' startingAt: stateAlpha for: '0'.
	recognizer next.
	recognizer back.
	markovChain remove: transitionAlphaBeta.
	recordedEvents removeAll.
	recognizer next.
	self assert: recordedEvents last class identicalTo: OPMcRecognizerFailure.
	self deny: recognizer canContinue description: 'Failing transition selection during replay must halt simulation'
]

{ #category : 'tests' }
OPMcRecognizerTest >> testRecognizerEventAccessors [

	| enterEvent leaveEvent successEvent failureEvent |
	enterEvent := OPMcRecognizerEnter place: stateAlpha.
	leaveEvent := OPMcRecognizerLeave place: transitionAlphaBeta.
	successEvent := OPMcRecognizerSuccess place: stateGamma.
	failureEvent := OPMcRecognizerFailure place: stateBeta.

	self assert: enterEvent place identicalTo: stateAlpha.
	self assert: leaveEvent place identicalTo: transitionAlphaBeta.
	self assert: successEvent place identicalTo: stateGamma.
	self assert: failureEvent place identicalTo: stateBeta.

	enterEvent place: stateBeta.
	self assert: enterEvent place identicalTo: stateBeta
]
