"
Diagram element representing a Markov Chain transition edge.
Manages the rendering logic and label attachments of its underlying Roassal shape.
"
Class {
	#name : 'OPMcTransitionShape',
	#superclass : 'OPEdge',
	#category : 'OpenPonk-MarkovChains-DiagramElements',
	#package : 'OpenPonk-MarkovChains',
	#tag : 'DiagramElements'
}

{ #category : 'initialization' }
OPMcTransitionShape >> createOwnedElementsWithoutController [

	self ownedElements ifNotEmpty: [ ^ self ].
	OPMcTransitionLabel in: self
]

{ #category : 'rendering' }
OPMcTransitionShape >> renderBasicShape [

	^ (self source = self target
		   ifTrue: [ OPRSBezier ]
		   ifFalse: [ OPRSPolyline ]) new
		  markerEnd: OPRSMarkerBuilder arrow;
		  attachPoint: (RSBorderAttachPoint new offset: -10);
		  controlPointsController: OPRSDraggableCPController new;
		  addInteraction: OPRSDraggableControlPoints;
		  color: self diagramTheme inkColor;
		  from: self source roassalShape;
		  to: self target roassalShape;
		  yourself
]

{ #category : 'rendering' }
OPMcTransitionShape >> updateOwnRenderFromTheme [

	self updateStrokeColorFromTheme.
	super updateOwnRenderFromTheme
]

{ #category : 'rendering' }
OPMcTransitionShape >> updateStrokeColorFromTheme [

	self roassalShape color: self diagramTheme inkColor
]
