"
Visual box (Morph) representing a single terminal symbol or step in the Markov Chain simulation input sequence.
"
Class {
	#name : 'OPMcTerminalBoxMorph',
	#superclass : 'BorderedMorph',
	#instVars : [
		'colors',
		'state'
	],
	#category : 'OpenPonk-MarkovChains-Simulations',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'Simulations'
}

{ #category : 'updating' }
OPMcTerminalBoxMorph >> applyState: aStateSymbol [

	state := aStateSymbol.
	self borderColor: (self borderColorForState: aStateSymbol).
	self color: (colors at: aStateSymbol)
]

{ #category : 'updating' }
OPMcTerminalBoxMorph >> borderColorForState: aStateSymbol [

	aStateSymbol == #processed ifTrue: [ ^ self diagramTheme warningColor ].
	aStateSymbol == #failure ifTrue: [ ^ self diagramTheme errorColor ].
	aStateSymbol == #success ifTrue: [ ^ self diagramTheme successColor ].
	^ self diagramTheme inkColor
]

{ #category : 'accessing - defaults' }
OPMcTerminalBoxMorph >> defaultBorderColor [

	^ self diagramTheme inkColor
]

{ #category : 'accessing - defaults' }
OPMcTerminalBoxMorph >> defaultBorderWidth [
	^ 1
]

{ #category : 'accessing - defaults' }
OPMcTerminalBoxMorph >> defaultBounds [
	^ 0 @ 0 corner: 25 @ 25
]

{ #category : 'accessing - defaults' }
OPMcTerminalBoxMorph >> defaultColor [

	^ self theme windowColor
]

{ #category : 'accessing' }
OPMcTerminalBoxMorph >> diagramTheme [

	^ OPDiagramTheme forUITheme: self theme
]

{ #category : 'updating' }
OPMcTerminalBoxMorph >> failure [

	self applyState: #failure
]

{ #category : 'initialization' }
OPMcTerminalBoxMorph >> initialize [

	super initialize.
	state := #normal.
	self initializeColorScheme.
	self
		layoutPolicy: StackLayout new;
		cellPositioning: #center;
		cellInset: 5;
		normal
]

{ #category : 'initialization' }
OPMcTerminalBoxMorph >> initializeColorScheme [

	| theme |
	theme := self diagramTheme.
	colors := {
		          (#normal -> self theme windowColor).
		          (#processed -> (theme adaptFillColor: Color paleOrange)).
		          (#failure -> (theme adaptFillColor: Color paleRed)).
		          (#success -> (theme adaptFillColor: Color paleGreen)) } asDictionary
]

{ #category : 'accessing' }
OPMcTerminalBoxMorph >> morphForTerminal: aSymbol [
	^ aSymbol asMorph
]

{ #category : 'updating' }
OPMcTerminalBoxMorph >> normal [

	self applyState: #normal
]

{ #category : 'updating' }
OPMcTerminalBoxMorph >> processed [

	self applyState: #processed
]

{ #category : 'updating' }
OPMcTerminalBoxMorph >> success [

	self applyState: #success
]

{ #category : 'accessing' }
OPMcTerminalBoxMorph >> terminal: aSymbol [
	self submorphsDo: #delete.
	self addMorph: (self morphForTerminal: aSymbol).
	self bounds: (self submorphs last bounds expandBy: 4)
]

{ #category : 'theme' }
OPMcTerminalBoxMorph >> themeChanged [

	self initializeColorScheme.
	self applyState: state.
	super themeChanged
]
