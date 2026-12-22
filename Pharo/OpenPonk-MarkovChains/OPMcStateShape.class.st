"
Diagram element representing a Markov Chain state.
Manages the rendering details of its underlying Roassal shape, including the state label and bounding geometry.
"
Class {
	#name : 'OPMcStateShape',
	#superclass : 'OPMcAbstractStateShape',
	#instVars : [
		'label'
	],
	#category : 'OpenPonk-MarkovChains-DiagramElements',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'DiagramElements'
}

{ #category : 'accessing' }
OPMcStateShape >> attachedShapes [

	^ super attachedShapes , { label }
]

{ #category : 'removing' }
OPMcStateShape >> removeRender [

	super removeRender.
	label := nil
]

{ #category : 'rendering' }
OPMcStateShape >> renderBasicShape [

	^ RSCircle new
		  size: 50;
		  color: self diagramTheme surfaceColor;
		  border: (RSBorder new
				   color: self diagramTheme inkColor;
				   width: 1.5;
				   yourself);
		  yourself
]

{ #category : 'rendering' }
OPMcStateShape >> renderShapeDetails [

	super renderShapeDetails.

	label := RSLabel new
		         color: self diagramTheme textColor;
		         height: 11;
		         model: self;
		         yourself.
	RSLocation new stick: label on: self roassalShape.
	self canvas add: label
]

{ #category : 'interactions' }
OPMcStateShape >> selectableInteraction [

	^ super selectableInteraction
		  highlightBorderColor: [ self diagramTheme selectionColor ];
		  yourself
]

{ #category : 'rendering' }
OPMcStateShape >> updateBorderColorFromTheme [

	self roassalShape borderColor: self diagramTheme inkColor
]

{ #category : 'rendering' }
OPMcStateShape >> updateOwnRenderFromTheme [

	self roassalShape color: self diagramTheme surfaceColor.
	self updateBorderColorFromTheme.
	label color: self diagramTheme textColor.
	super updateOwnRenderFromTheme
]

{ #category : 'rendering' }
OPMcStateShape >> updateRenderFromModel [

	label text: self modelElement name.
	super updateRenderFromModel.
	roassalShape signalUpdate
]
