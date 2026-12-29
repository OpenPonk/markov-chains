"
Simulates and tracks state transitions over a Markov Chain model. It manages input sequences, probability-based random walks, and triggers events upon state changes.
"
Class {
	#name : 'OPMcRecognizer',
	#superclass : 'OPAnnouncableObject',
	#instVars : [
		'input',
		'consumed',
		'path',
		'current',
		'canContinue',
		'idle',
		'globalCounter',
		'consumedBack',
		'activationCounts',
		'randomGenerator'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'private' }
OPMcRecognizer class >> parseFiniteFloatFrom: aString [

	| trimmed stream parsed floatValue |
	trimmed := aString asString trimBoth.
	trimmed isEmpty ifTrue: [ ^ nil ].
	stream := trimmed readStream.
	parsed := Number readFrom: stream ifFail: [ ^ nil ].
	stream atEnd ifFalse: [ ^ nil ].
	floatValue := parsed asFloat.
	(floatValue isNaN or: [ floatValue isInfinite ]) ifTrue: [ ^ nil ].
	^ floatValue
]

{ #category : 'parsing' }
OPMcRecognizer class >> parseProbabilityFrom: aString [

	| trimmed slashIndex numerator denominator floatValue |
	aString ifNil: [ ^ nil ].
	trimmed := aString asString trimBoth.
	trimmed isEmpty ifTrue: [ ^ nil ].
	slashIndex := trimmed indexOf: $/.
	slashIndex > 0 ifTrue: [
			numerator := self parseFiniteFloatFrom: (trimmed copyFrom: 1 to: slashIndex - 1).
			denominator := self parseFiniteFloatFrom: (trimmed copyFrom: slashIndex + 1 to: trimmed size).
			(numerator isNil or: [ denominator isNil or: [ numerator < 0.0 or: [ denominator <= 0.0 ] ] ]) ifTrue: [ ^ nil ].
			^ numerator / denominator ].
	floatValue := self parseFiniteFloatFrom: trimmed.
	(floatValue isNil or: [ floatValue < 0.0 ]) ifTrue: [ ^ nil ].
	^ floatValue
]

{ #category : 'constants' }
OPMcRecognizer class >> probabilitySumTolerance [

	^ 0.0001
]

{ #category : 'accessing' }
OPMcRecognizer >> activationsOf: aState [

	^ activationCounts at: aState ifAbsent: [ 0 ]
]

{ #category : 'accessing' }
OPMcRecognizer >> allStates [

	| visited |
	visited := Set new.
	^ path select: [ :element |
			  (visited includes: element)
				  ifTrue: [ false ]
				  ifFalse: [
						  visited add: element.
						  true ] ]
]

{ #category : 'accessing' }
OPMcRecognizer >> back [

	consumed ifEmpty: [ ^ self ].
	canContinue := true.
	consumed top isState ifTrue: [
			self decrementActivationsOf: consumed top.
			self decrementGCInclZero ].
	consumedBack push: consumed pop.
	self goTo: consumedBack top
]

{ #category : 'accessing' }
OPMcRecognizer >> backPredicted [

	consumed ifEmpty: [ ^ self ].
	canContinue := true.
	consumed top isState ifTrue: [
			self decrementActivationsOf: consumed top.
			self decrementGCInclZero ].
	consumedBack push: consumed pop.
	self goTo: consumedBack top
]

{ #category : 'API' }
OPMcRecognizer >> beComplete [

	self completeWithTargetCount: input asNumber
]

{ #category : 'actions' }
OPMcRecognizer >> beCompletePredicted [

	self completeWithTargetCount: input size
]

{ #category : 'terminators' }
OPMcRecognizer >> beFailure [

	self beFailureWithReason: ''
]

{ #category : 'terminators' }
OPMcRecognizer >> beFailureWithReason: aString [

	self announce: (OPMcRecognizerFailure place: current reason: aString)
]

{ #category : 'terminators' }
OPMcRecognizer >> beSuccess [
	self announce: (OPMcRecognizerSuccess place: current)
	
		
]

{ #category : 'testing' }
OPMcRecognizer >> canContinue [

	^ canContinue
]

{ #category : 'private' }
OPMcRecognizer >> completeWithTargetCount: aTargetCount [

	self completeWithTargetCount: aTargetCount failureReason: ''
]

{ #category : 'private' }
OPMcRecognizer >> completeWithTargetCount: aTargetCount failureReason: aReasonString [

	globalCounter = aTargetCount
		ifTrue: [ self beSuccess ]
		ifFalse: [ self beFailureWithReason: aReasonString ].
	canContinue := false
]

{ #category : 'accessing' }
OPMcRecognizer >> consumed [
	^ consumed
]

{ #category : 'accessing' }
OPMcRecognizer >> consumedBackEmpty [

	| transition |
	current isTransition ifTrue: [
			consumed push: current.
			^ self goTo: current target ].

	(current name = (input at: input size asInteger) asString and: [ globalCounter = input size ]) ifTrue: [
		^ self beCompletePredicted ].

	path push: current.
	consumed push: current.
	self incrementActivationsOf: current.
	self incrementGCInclZero.

	(current name = (input at: input size asInteger) asString and: [ globalCounter = input size ]) ifTrue: [
		^ self beCompletePredicted ].

	current outgoing do: [ :each | each target name = (input at: globalCounter + 1) asString ifTrue: [ transition := each ] ].

	transition ifNil: [
		^ self completeWithTargetCount: input size failureReason: (self missingPredictedTransitionReasonFrom: current) ].
	self goTo: transition
]

{ #category : 'accessing' }
OPMcRecognizer >> consumedBackNotEmpty [

	| transition |
	consumed push: consumedBack pop.
	consumedBack isEmpty
		ifTrue: [
				consumed top isState
					ifTrue: [
							self incrementGCInclZero.
							self incrementActivationsOf: consumed top.
							(current name = (input at: input size asInteger) asString and: [ globalCounter = input size ]) ifTrue: [
								^ self beCompletePredicted ].
							globalCounter < input size ifTrue: [
								current outgoing do: [ :each | each target name = (input at: globalCounter + 1) asString ifTrue: [ transition := each ] ] ].
							transition ifNil: [
								^ self completeWithTargetCount: input size failureReason: (self missingPredictedTransitionReasonFrom: current) ].
							self goTo: transition ]
					ifFalse: [ ^ self goTo: consumed top target ] ]
		ifFalse: [
				consumed top isState ifTrue: [
						self incrementGCInclZero.
						self incrementActivationsOf: consumed top ].
				^ self goTo: consumedBack top ]
]

{ #category : 'private' }
OPMcRecognizer >> decrementActivationsOf: aState [

	| currentCount |
	currentCount := self activationsOf: aState.
	activationCounts at: aState put: (currentCount < 2
			 ifTrue: [ 0 ]
			 ifFalse: [ currentCount - 1 ])
]

{ #category : 'actions' }
OPMcRecognizer >> decrementGC [

	self decrementGlobalCounterWithFloor: 1
]

{ #category : 'actions' }
OPMcRecognizer >> decrementGCInclZero [

	self decrementGlobalCounterWithFloor: 0
]

{ #category : 'private' }
OPMcRecognizer >> decrementGlobalCounterWithFloor: anInteger [

	globalCounter := globalCounter = 1
		                 ifTrue: [ anInteger ]
		                 ifFalse: [ globalCounter - 1 ]
]

{ #category : 'accessing' }
OPMcRecognizer >> globalCounter [
	^ globalCounter
]

{ #category : 'private' }
OPMcRecognizer >> goTo: aPlace [
	current ifNotNil: [ self announce: (OPMcRecognizerLeave place: current) ].
	current := aPlace.
	self announce: (OPMcRecognizerEnter place: current)
]

{ #category : 'private' }
OPMcRecognizer >> incrementActivationsOf: aState [

	activationCounts at: aState put: (self activationsOf: aState) + 1
]

{ #category : 'actions' }
OPMcRecognizer >> incrementGC [

	self incrementGlobalCounterWithDefault: 1
]

{ #category : 'actions' }
OPMcRecognizer >> incrementGCInclZero [

	self incrementGlobalCounterWithDefault: 0
]

{ #category : 'private' }
OPMcRecognizer >> incrementGlobalCounterWithDefault: anInteger [

	globalCounter := globalCounter ifNil: [ anInteger ] ifNotNil: [ globalCounter + 1 ]
]

{ #category : 'initialization' }
OPMcRecognizer >> initialize [

	super initialize.
	path := Stack new.
	consumed := Stack new.
	consumedBack := Stack new.
	activationCounts := IdentityDictionary new.
	randomGenerator := Random new.
	canContinue := false
]

{ #category : 'private' }
OPMcRecognizer >> initializeInput: aCollection startingAt: aState for: idleTime initialCounter: anInteger [

	self resetWithInitialCounter: anInteger.
	input := aCollection.
	idle := idleTime.
	self goTo: aState.
	globalCounter := anInteger
]

{ #category : 'accessing' }
OPMcRecognizer >> input: aCollection startingAt: aState [ 
	self reset.
	input := aCollection.
	self goTo: aState "outgoing anyOne target"
]

{ #category : 'accessing' }
OPMcRecognizer >> input: aCollection startingAt: aState for: idleTime [

	self
		initializeInput: aCollection
		startingAt: aState
		for: idleTime
		initialCounter: 0
]

{ #category : 'stepping' }
OPMcRecognizer >> inputFinished [
	((current name = (input at: input size asInteger) asString) & (globalCounter = input size)) 		
		ifTrue: [ ^ self beCompletePredicted  ].
]

{ #category : 'accessing' }
OPMcRecognizer >> inputPosition [
	^ "path size + 1" globalCounter
]

{ #category : 'accessing' }
OPMcRecognizer >> inputPositionExclNil [
	^ globalCounter + 1
]

{ #category : 'accessing - Action' }
OPMcRecognizer >> inputs [
	^ input
]

{ #category : 'testing' }
OPMcRecognizer >> isInputEmpty [
	^ current isState & input isEmpty
]

{ #category : 'testing' }
OPMcRecognizer >> isPathEmpty [
	^ path isEmpty
]

{ #category : 'private' }
OPMcRecognizer >> missingPredictedTransitionReasonFrom: aState [

	| expectedName |
	expectedName := globalCounter < input size
		                ifTrue: [ (input at: globalCounter + 1) asString ]
		                ifFalse: [ '' ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: 'Stopped at '''.
			  stream nextPutAll: (self stateDisplayNameFor: aState).
			  stream nextPutAll: ''': no outgoing transition to '''.
			  stream nextPutAll: expectedName.
			  stream nextPutAll: '''.' ]
]

{ #category : 'accessing' }
OPMcRecognizer >> next [

	| transition targetSteps |
	canContinue ifFalse: [ ^ self beComplete ].
	targetSteps := input asNumber.
	consumedBack isNotEmpty ifTrue: [
			consumed push: consumedBack pop.
			consumed top isState ifTrue: [
					self incrementActivationsOf: consumed top.
					self incrementGCInclZero.
					globalCounter = targetSteps ifTrue: [ ^ self beComplete ] ].
			consumedBack isNotEmpty ifTrue: [ ^ self goTo: consumedBack top ].
			consumed top isTransition ifTrue: [ ^ self goTo: consumed top target ].
			transition := self selectRandomTransitionFrom: current.
			transition ifNil: [ ^ self ].
			^ self goTo: transition ].
	consumed push: current.
	current isTransition ifTrue: [ ^ self goTo: current target ].
	path push: current.
	self incrementActivationsOf: current.
	self incrementGCInclZero.
	globalCounter = targetSteps ifTrue: [ ^ self beComplete ].
	transition := self selectRandomTransitionFrom: current.
	transition ifNil: [ ^ self ].
	self goTo: transition
]

{ #category : 'stepping' }
OPMcRecognizer >> nextPredicted [
	consumedBack isNotEmpty 
		ifTrue:[ self consumedBackNotEmpty ]
		ifFalse: [ self consumedBackEmpty ]. 
]

{ #category : 'private' }
OPMcRecognizer >> nextRandomUnit [

	^ randomGenerator next
]

{ #category : 'stepping' }
OPMcRecognizer >> nextUpToEnd [

	self runUntilStoppedUsing: [ self next ]
]

{ #category : 'stepping' }
OPMcRecognizer >> nextUpToEndPredicted [

	self runUntilStoppedUsing: [ self nextPredicted ]
]

{ #category : 'private' }
OPMcRecognizer >> noOutgoingTransitionsReasonFor: aState [

	^ String streamContents: [ :stream |
			  stream nextPutAll: 'Stopped at '''.
			  stream nextPutAll: (self stateDisplayNameFor: aState).
			  stream nextPutAll: ''': state has no outgoing transitions (add transitions or a 1.0 self-loop).' ]
]

{ #category : 'private' }
OPMcRecognizer >> noTransitionSelectedReasonFor: aState probabilitySum: aFloat hasInvalid: hasInvalid [

	^ String streamContents: [ :stream |
			  stream nextPutAll: 'Stopped at '''.
			  stream nextPutAll: (self stateDisplayNameFor: aState).
			  hasInvalid
				  ifTrue: [ stream nextPutAll: ''': invalid transition probability (expected non-negative numbers summing to 1.0).' ]
				  ifFalse: [
						  stream nextPutAll: ''': no transition chosen (outgoing probabilities sum to '.
						  stream print: (aFloat round: 4).
						  stream nextPutAll: ' instead of 1.0).' ] ]
]

{ #category : 'actions' }
OPMcRecognizer >> pause [
	canContinue := false
	
"be complete when path reaches a length equals idle (steps given by the user)"
]

{ #category : 'accessing' }
OPMcRecognizer >> predictedInput: aCollection startingAt: aState for: idleTime [

	self
		initializeInput: aCollection
		startingAt: aState
		for: idleTime
		initialCounter: 0
]

{ #category : 'initialization' }
OPMcRecognizer >> reset [

	self resetWithInitialCounter: 0
]

{ #category : 'actions' }
OPMcRecognizer >> resetActivations [

	activationCounts removeAll
]

{ #category : 'initialization' }
OPMcRecognizer >> resetPredicted [

	self resetWithInitialCounter: 0
]

{ #category : 'private' }
OPMcRecognizer >> resetWithInitialCounter: anInteger [

	path := Stack new.
	consumed := Stack new.
	consumedBack := Stack new.
	self resetActivations.
	canContinue := true.
	globalCounter := anInteger
]

{ #category : 'stepping - auto' }
OPMcRecognizer >> resume [
	canContinue := true
	
"be complete when path reaches a length equals idle (steps given by the user)"
]

{ #category : 'private' }
OPMcRecognizer >> runUntilStoppedUsing: aStepBlock [

	[ canContinue ] whileTrue: [ aStepBlock value ]
]

{ #category : 'private' }
OPMcRecognizer >> selectRandomTransitionFrom: aState [

	| outgoingTransitions roll sum selected hasInvalid |
	outgoingTransitions := aState outgoing.
	outgoingTransitions ifEmpty: [
			self completeWithTargetCount: input asNumber failureReason: (self noOutgoingTransitionsReasonFor: aState).
			^ nil ].
	roll := self nextRandomUnit.
	sum := 0.0.
	selected := nil.
	hasInvalid := false.
	outgoingTransitions do: [ :eachTransition |
			(self class parseProbabilityFrom: eachTransition name) ifNil: [ hasInvalid := true ] ifNotNil: [ :weight |
					weight > 0.0 ifTrue: [
							sum := sum + weight.
							(selected isNil and: [ roll < sum ]) ifTrue: [ selected := eachTransition ] ] ] ].
	(hasInvalid or: [ sum > (1.0 + self class probabilitySumTolerance) or: [ selected isNil ] ]) ifTrue: [
			self
				completeWithTargetCount: input asNumber
				failureReason: (self noTransitionSelectedReasonFor: aState probabilitySum: sum hasInvalid: hasInvalid).
			^ nil ].
	^ selected
]

{ #category : 'private' }
OPMcRecognizer >> stateDisplayNameFor: aState [

	^ (aState name ifNil: [ '' ]) ifEmpty: [ 'unnamed' ]
]

{ #category : 'actions' }
OPMcRecognizer >> stop [

	self stopWithInitialCounter: 0
]

{ #category : 'actions' }
OPMcRecognizer >> stopPredicted [

	self stopWithInitialCounter: 0
]

{ #category : 'private' }
OPMcRecognizer >> stopWithInitialCounter: anInteger [

	canContinue := false.
	path := Stack new.
	consumed := Stack new.
	consumedBack := Stack new.
	globalCounter := anInteger
]
