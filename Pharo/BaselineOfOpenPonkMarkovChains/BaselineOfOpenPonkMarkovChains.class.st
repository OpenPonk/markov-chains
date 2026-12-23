"
Metacello baseline for the OpenPonk Markov Chains plugin, defining its package dependencies and load configurations.
"
Class {
	#name : 'BaselineOfOpenPonkMarkovChains',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfOpenPonkMarkovChains',
	#package : 'BaselineOfOpenPonkMarkovChains'
}

{ #category : 'baselines' }
BaselineOfOpenPonkMarkovChains >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec baseline: 'Mustache' with: [ spec repository: 'github://noha/mustache:a8db6a2' ].
			spec baseline: 'OpenPonk' with: [ spec repository: 'github://OpenPonk/openponk' ].
			spec baseline: 'OpenPonkModel' with: [ spec repository: 'github://OpenPonk/openponk-model' ].
			spec baseline: 'OpenPonkSimulation' with: [
					spec
						repository: 'github://OpenPonk/simulation';
						loads: 'plugin' ].
			spec package: 'OpenPonk-MarkovChains' with: [ spec requires: #( 'OpenPonkModel' 'OpenPonkSimulation' 'Mustache' ) ].
			spec package: 'OpenPonk-MarkovChains-Tests' with: [ spec requires: #( 'OpenPonk-MarkovChains' ) ].
			spec group: 'plugin' with: #( 'OpenPonk-MarkovChains' 'OpenPonk-MarkovChains-Tests' ).
			spec group: 'default' with: #( 'OpenPonk' 'plugin' ) ]
]
