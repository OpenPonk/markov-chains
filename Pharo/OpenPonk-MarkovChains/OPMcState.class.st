"
Model representing a state in a Markov Chain diagram.
"
Class {
	#name : 'OPMcState',
	#superclass : 'OPMcVertex',
	#category : 'OpenPonk-MarkovChains-Models',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Models'
}

{ #category : 'DynaCASE-FSM-GraphML-accessing' }
OPMcState >> graphmlType [
	^ #regular
]

{ #category : 'testing' }
OPMcState >> isNormal [
	^ true
]
