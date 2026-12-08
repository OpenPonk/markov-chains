"
Abstract base class for visual representations of Markov Chain states.
Provides basic adornment behavior and interaction definitions for the diagram.
"
Class {
	#name : 'OPMcAbstractStateShape',
	#superclass : 'OPBoundNode',
	#instVars : [
		'adornmentCreationBlock',
		'adornmentBuilder'
	],
	#category : 'OpenPonk-MarkovChains-DiagramElements',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'DiagramElements'
}

{ #category : 'accessing' }
OPMcAbstractStateShape >> adornmentCreationBlock: aBlock [

	adornmentCreationBlock := aBlock
]

{ #category : 'interactions' }
OPMcAbstractStateShape >> configuredAdornmentBuilder [

	| builder |
	builder := OPRSAdornmentBuilder new.
	builder horizontalLocation
		outer;
		right.
	builder verticalLocation
		inner;
		middle.
	builder directionDown.
	adornmentCreationBlock value: builder.
	^ builder
]

{ #category : 'interactions' }
OPMcAbstractStateShape >> hideAdornments [

	adornmentBuilder ifNil: [ ^ self ].
	adornmentBuilder hide.
	adornmentBuilder := nil
]

{ #category : 'removing' }
OPMcAbstractStateShape >> removeRender [

	self hideAdornments.
	super removeRender
]

{ #category : 'interactions' }
OPMcAbstractStateShape >> selectableInteraction [

	| selectableInteraction |
	selectableInteraction := OPRSSelectable new.
	adornmentCreationBlock ifNil: [ ^ selectableInteraction ].
	selectableInteraction
		when: RSHighlightEvent do: [ :event | self showAdornmentsOn: event shape ] for: self;
		when: RSUnHighlightEvent do: [ self hideAdornments ] for: self.
	^ selectableInteraction
]

{ #category : 'interactions' }
OPMcAbstractStateShape >> showAdornmentsOn: aShape [

	self hideAdornments.
	adornmentBuilder := self configuredAdornmentBuilder.
	adornmentBuilder showOn: aShape
]

{ #category : 'rendering' }
OPMcAbstractStateShape >> updateRenderFromTheme [

	adornmentBuilder ifNotNil: [ self showAdornmentsOn: self roassalShape ].
	super updateRenderFromTheme.
	self roassalShape signalUpdate
]
