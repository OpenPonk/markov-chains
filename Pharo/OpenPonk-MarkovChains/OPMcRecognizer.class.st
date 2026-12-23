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
		'activationCounts'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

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
			self decrementGC ].
	consumedBack push: consumed pop.
	consumed ifEmpty: [
			self goTo: consumedBack top.
			^ self ].
	self goTo: consumed top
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
	self announce: (OPMcRecognizerFailure place: current).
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

	(current outgoing isNil or: [ globalCounter = aTargetCount ])
		ifTrue: [ self beSuccess ]
		ifFalse: [ self beFailure ].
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

	transition ifNil: [ ^ self beCompletePredicted ].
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
							transition ifNil: [ ^ self beCompletePredicted ].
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
		initialCounter: 1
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

{ #category : 'accessing' }
OPMcRecognizer >> next [

	| transition sum probability |
	consumedBack isNotEmpty
		ifTrue: [
				canContinue ifFalse: [ ^ self beComplete ].
				current isTransition ifTrue: [
						consumed push: consumedBack pop.
						^ self goTo: current target ].
				((current isState and: [ current outgoing isNil ]) or: [ globalCounter = input asNumber ]) ifTrue: [
						self incrementActivationsOf: current.
						^ self beComplete ].
				(current isState and: [ consumed size > 1 ]) ifTrue: [
						self incrementActivationsOf: current.
						self incrementGC ].
				consumed push: consumedBack pop.
				consumedBack isNotEmpty ifTrue: [ ^ self goTo: consumedBack top ].
				consumed top isTransition ifTrue: [ ^ self goTo: consumed top target ] ]
		ifFalse: [
				consumed push: current.
				canContinue ifFalse: [ ^ self beComplete ].
				current isTransition ifTrue: [ ^ self goTo: current target ].
				((current isState and: [ current outgoing isNil ]) or: [ globalCounter = input asNumber ]) ifTrue: [
						path push: current.
						self incrementActivationsOf: current.
						^ self beComplete ].
				(current isState and: [ consumed size > 1 ]) ifTrue: [
						path push: current.
						self incrementActivationsOf: current.
						self incrementGC ] ].

	probability := (0 to: 100) atRandom.
	sum := 0.
	current outgoing do: [ :each |
			sum := sum + (each name asNumber * 100).
			(probability <= sum and: [ transition isNil ]) ifTrue: [ transition := each ] ].
	transition ifNil: [ ^ self beComplete ].
	self goTo: transition
]

{ #category : 'stepping' }
OPMcRecognizer >> nextPredicted [
	consumedBack isNotEmpty 
		ifTrue:[ self consumedBackNotEmpty ]
		ifFalse: [ self consumedBackEmpty ]. 
]

{ #category : 'stepping' }
OPMcRecognizer >> nextUpToEnd [

	self runUntilStoppedUsing: [ self next ]
]

{ #category : 'stepping' }
OPMcRecognizer >> nextUpToEndPredicted [

	self runUntilStoppedUsing: [ self nextPredicted ]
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

	self resetWithInitialCounter: 1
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

{ #category : 'actions' }
OPMcRecognizer >> stop [

	self stopWithInitialCounter: 1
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
