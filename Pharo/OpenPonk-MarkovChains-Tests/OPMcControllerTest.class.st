"
Tests diagram controller interactions, transition matrix coordination, and canvas events for Markov Chains.
"
Class {
	#name : 'OPMcControllerTest',
	#superclass : 'OPAbstractDiagramControllerTest',
	#category : 'OpenPonk-MarkovChains-Tests-Controllers',
	#package : 'OpenPonk-MarkovChains-Tests',
	#tag : 'Controllers'
}

{ #category : 'constants' }
OPMcControllerTest >> controllerClass [
	^ OPMcController
]

{ #category : 'accessing' }
OPMcControllerTest >> diagramModelClass [
	^ OPMc
]

{ #category : 'constants' }
OPMcControllerTest >> modelClass [
	^ OPMc
]

{ #category : 'tests' }
OPMcControllerTest >> testControllerFactory [

	| factory |
	factory := controller controllerFactory.
	self assert: factory class identicalTo: OPControllerFactory.
	self assert: (factory hasControllerFor: OPMcState new) description: 'Controller factory must register OPMcState'.
	self assert: (factory hasControllerFor: OPMcTransition new) description: 'Controller factory must register OPMcTransition'.
	self deny: (factory hasControllerFor: OPMc new) description: 'Controller factory must not register diagram model OPMc'
]

{ #category : 'tests' }
OPMcControllerTest >> testInitializePalette [

	| palette entries stateEntry transitionEntry |
	palette := OPPalette new.
	controller initializePalette: palette.
	self assert: palette items size equals: 4.
	entries := palette items select: [ :eachItem | eachItem isKindOf: OPPaletteEntry ].
	self assertCollection: (entries collect: #label) hasSameElements: #( 'Select' 'State' 'Transition' ).

	stateEntry := entries detect: [ :eachEntry | eachEntry label = 'State' ].
	transitionEntry := entries detect: [ :eachEntry | eachEntry label = 'Transition' ].
	stateEntry click.
	self assert: palette selectedTool class identicalTo: OPNodeCreationTool.
	self assert: (palette selectedTool instVarNamed: #factory) value class identicalTo: OPMcStateController.

	transitionEntry click.
	self assert: palette selectedTool class identicalTo: OPConnectionCreationTool.
	self assert: (palette selectedTool instVarNamed: #factory) value class identicalTo: OPMcTransitionController
]

{ #category : 'tests' }
OPMcControllerTest >> testNoteAndBoundarySurviveNewControllerForUndoRedoAndTabReopen [

	| undoManager diagram projectController noteCommand boundaryCommand reopenedCanvas reopenedController |
	self assert: (controller newControllerFor: OPNote new) class identicalTo: OPNoteController.
	self assert: (controller newControllerFor: OPBoundary new) class identicalTo: OPBoundaryController.

	projectController := controller projectController.
	undoManager := projectController undoManager.
	diagram := controller diagramElement.

	noteCommand := OPCreateNodeCommand
		               controller: OPNoteController new
		               parentModel: model
		               diagramController: controller
		               position: 40 @ 40.
	boundaryCommand := OPCreateNodeCommand
		                   controller: OPBoundaryController new
		                   parentModel: model
		                   diagramController: controller
		                   position: 120 @ 80.
	undoManager execute: noteCommand.
	undoManager execute: boundaryCommand.

	undoManager undo.
	undoManager undo.
	undoManager redo.
	undoManager redo.
	self assert: (controller controllerForModel: noteCommand diagramElement) class identicalTo: OPNoteController.
	self assert: (controller controllerForModel: boundaryCommand diagramElement) class identicalTo: OPBoundaryController.

	projectController removeDiagramController: controller.
	controller removeAllControllers.
	controller removeController.

	reopenedCanvas := RSCanvas new.
	diagram canvas: reopenedCanvas.
	reopenedController := OPMcController new.
	projectController addDiagramController: reopenedController.
	reopenedController
		model: model;
		diagramElement: diagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: reopenedCanvas;
				 yourself).
	reopenedController showDiagramElement: diagram.

	self assert: (reopenedController controllerForModel: noteCommand diagramElement) class identicalTo: OPNoteController.
	self assert: (reopenedController controllerForModel: boundaryCommand diagramElement) class identicalTo: OPBoundaryController
]
