"
Verifies structural hierarchy, model class mappings, attachment helpers, and icon definitions across Markov chain view models.
"
Class {
	#name : 'OPMcViewModelTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-MarkovChains-Tests-ViewModels',
	#package : 'OpenPonk-MarkovChains-Tests',
	#tag : 'ViewModels'
}

{ #category : 'tests' }
OPMcViewModelTest >> testRelatedElementsAndVertexDependentElementsPreserveOrderAndDeduplicateSelfLoops [

	| markovChain stateA stateB transitionIn1 transitionIn2 selfLoop transitionOut1 transitionOut2 stateViewModel expectedOrder |
	markovChain := OPMc named: 'Chain'.
	stateA := OPMcState named: 'A'.
	stateB := OPMcState named: 'B'.
	transitionIn1 := (stateB => stateA)
		                 name: '0.2';
		                 yourself.
	transitionIn2 := (stateB => stateA)
		                 name: '0.3';
		                 yourself.
	selfLoop := (stateA => stateA)
		            name: '0.1';
		            yourself.
	transitionOut1 := (stateA => stateB)
		                  name: '0.4';
		                  yourself.
	transitionOut2 := (stateA => stateB)
		                  name: '0.5';
		                  yourself.
	markovChain addAll: {
			stateA.
			stateB.
			transitionIn1.
			transitionIn2.
			selfLoop.
			transitionOut1.
			transitionOut2 }.

	expectedOrder := {
		                 transitionIn1.
		                 transitionIn2.
		                 selfLoop.
		                 transitionOut1.
		                 transitionOut2 }.
	self assert: stateA relatedElements isSequenceable description: 'Markov vertex relatedElements must be sequenceable'.
	self assert: stateA relatedElements asArray equals: expectedOrder.

	stateViewModel := OPMcStateViewModel new model: stateA.
	self assert: stateViewModel dependentElements isSequenceable description: 'Markov vertex dependentElements must be sequenceable'.
	self assert: stateViewModel dependentElements asArray equals: expectedOrder
]

{ #category : 'tests' }
OPMcViewModelTest >> testSelfLoopTransitionIsNotDuplicatedInChildrenModels [

	| markovChain state selfLoop stateViewModel children |
	markovChain := OPMc named: 'SelfLoopChain'.
	state := OPMcState named: 'sunny'.
	selfLoop := (state => state)
		            name: '0.7';
		            yourself.
	markovChain addAll: {
			state.
			selfLoop }.
	stateViewModel := OPMcStateViewModel new model: state.

	children := stateViewModel childrenModels.

	self assert: children size equals: 1.
	self assertCollection: children hasSameElements: { selfLoop }
]

{ #category : 'tests' }
OPMcViewModelTest >> testViewModelChildrenDependentElementsAndIcons [

	| markovChain stateAlpha stateBeta transitionAlphaBeta mcViewModel stateAlphaViewModel stateBetaViewModel transitionViewModel |
	markovChain := OPMc named: 'Chain'.
	mcViewModel := OPMcViewModel new model: markovChain.
	self assertEmpty: mcViewModel childrenModels.
	self assert: mcViewModel modelRootViewModel identicalTo: mcViewModel.
	self assert: mcViewModel icon bits equals: OPMcIcons opMcDiagramIcon bits.

	stateAlpha := OPMcState named: 'alpha'.
	stateBeta := OPMcState named: 'beta'.
	transitionAlphaBeta := (stateAlpha => stateBeta)
		                       name: '0.5';
		                       yourself.
	markovChain addAll: {
			stateAlpha.
			stateBeta.
			transitionAlphaBeta }.

	self assertCollection: mcViewModel childrenModels hasSameElements: {
			stateAlpha.
			stateBeta }.

	stateAlphaViewModel := OPMcStateViewModel new model: stateAlpha.
	stateBetaViewModel := OPMcStateViewModel new model: stateBeta.
	self assert: stateAlphaViewModel icon bits equals: OPMcIcons opMcStateIcon bits.
	self assertCollection: stateAlphaViewModel childrenModels hasSameElements: { transitionAlphaBeta }.
	self assertCollection: stateAlphaViewModel dependentElements hasSameElements: { transitionAlphaBeta }.
	self assertCollection: stateBetaViewModel dependentElements hasSameElements: { transitionAlphaBeta }.

	transitionViewModel := OPMcTransitionViewModel new model: (OPMcTransition new
			                        name: '1.0';
			                        yourself).
	self assert: transitionViewModel icon bits equals: OPMcIcons opMcTransitionIcon bits.
	transitionViewModel attachModelFrom: stateAlphaViewModel to: stateBetaViewModel.
	self assert: transitionViewModel model source identicalTo: stateAlpha.
	self assert: transitionViewModel model target identicalTo: stateBeta
]

{ #category : 'tests' }
OPMcViewModelTest >> testViewModelMetadataAndClassMappings [

	self assert: OPMcVertexViewModel isAbstract description: 'Base vertex view model must report as abstract'.
	self deny: OPMcStateViewModel isAbstract description: 'State view model must not report as abstract'.
	self deny: OPMcViewModel isAbstract description: 'Diagram view model must not report as abstract'.
	self deny: OPMcTransitionViewModel isAbstract description: 'Transition view model must not report as abstract'.

	self assert: OPMcViewModel modelClass identicalTo: OPMc.
	self assert: OPMcViewModel commonModelClassPrefix equals: 'OPMc'.
	self assert: OPMcVertexViewModel modelClass identicalTo: OPMcVertex.
	self assert: OPMcStateViewModel modelClass identicalTo: OPMcState.
	self assert: OPMcTransitionViewModel modelClass identicalTo: OPMcTransition
]
