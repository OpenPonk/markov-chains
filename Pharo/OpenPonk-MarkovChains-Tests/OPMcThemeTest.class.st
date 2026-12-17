"
Tests light and dark diagram theme rendering, live theme switching, selection preservation, adornment refresh, simulator highlight adaptation, and application propagation for Markov Chain diagrams.
"
Class {
	#name : 'OPMcThemeTest',
	#superclass : 'TestCase',
	#instVars : [
		'existingWindows'
	],
	#category : 'OpenPonk-MarkovChains-Tests-DiagramElements',
	#package : 'OpenPonk-MarkovChains-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'helpers' }
OPMcThemeTest >> adornmentIconsFor: aShape in: aCanvas [

	^ aCanvas shapes select: [ :each | each model == aShape and: [ each class ~= RSBox ] ]
]

{ #category : 'helpers' }
OPMcThemeTest >> assertAdornmentIcons: adornmentIcons haveInkColor: expectedColor [

	self assert: adornmentIcons size equals: 2.
	self assert: (adornmentIcons detect: [ :each | each class = RSCircle ]) borderColor equals: expectedColor.
	self assert: (adornmentIcons detect: [ :each | each class = RSSVGPath ]) color equals: expectedColor
]

{ #category : 'running' }
OPMcThemeTest >> setUp [

	super setUp.
	existingWindows := (self currentWorld submorphs select: [ :eachMorph | eachMorph isSystemWindow ]) asIdentitySet
]

{ #category : 'running' }
OPMcThemeTest >> tearDown [

	| currentWindows |
	existingWindows ifNotNil: [
			currentWindows := (self currentWorld submorphs select: [ :eachMorph | eachMorph isSystemWindow ]) asIdentitySet.
			(currentWindows difference: existingWindows) do: #delete.
			existingWindows := nil ].
	super tearDown
]

{ #category : 'tests' }
OPMcThemeTest >> testShapesAndTransitionsRenderAndSwitchThemeLiveIncludingSelection [

	| lightTheme darkTheme canvas diagram firstStateModel secondStateModel transitionModel loopModel firstStateShape secondStateShape transitionShape loopShape secondSelectable transitionSelectable unrenderedState unrenderedTransition |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.
	diagram := OPOpenPonkDiagram new.
	diagram canvas: canvas.

	firstStateModel := OPMcState named: 'Sunny'.
	secondStateModel := OPMcState named: 'Rainy'.
	transitionModel := OPMcTransition from: firstStateModel to: secondStateModel named: '0.4'.
	loopModel := OPMcTransition from: secondStateModel to: secondStateModel named: '0.6'.

	firstStateShape := (OPMcStateShape in: diagram)
		                   modelElement: firstStateModel;
		                   yourself.
	secondStateShape := (OPMcStateShape in: diagram)
		                    modelElement: secondStateModel;
		                    yourself.
	transitionShape := (OPMcTransitionShape in: diagram)
		                   modelElement: transitionModel;
		                   source: firstStateShape;
		                   target: secondStateShape;
		                   yourself.
	loopShape := (OPMcTransitionShape in: diagram)
		             modelElement: loopModel;
		             source: secondStateShape;
		             target: secondStateShape;
		             yourself.

	unrenderedState := OPMcStateShape forModelElement: (OPMcState named: 'Unrendered').
	unrenderedState updateRenderFromTheme.
	unrenderedTransition := OPMcTransitionShape forModelElement: transitionModel.
	unrenderedTransition updateRenderFromTheme.
	secondSelectable := nil.
	transitionSelectable := nil.

	OPDiagramTheme use: lightTheme during: [
			firstStateShape renderIn: canvas.
			secondStateShape renderIn: canvas.
			transitionShape renderIn: canvas.
			loopShape renderIn: canvas.

			self assert: firstStateShape roassalShape color equals: lightTheme surfaceColor.
			self assert: firstStateShape roassalShape borderColor equals: lightTheme inkColor.
			self assert: firstStateShape attachedShapes first color equals: lightTheme textColor.

			self assert: secondStateShape roassalShape color equals: lightTheme surfaceColor.
			self assert: secondStateShape roassalShape borderColor equals: lightTheme inkColor.
			self assert: secondStateShape attachedShapes first color equals: lightTheme textColor.

			self assert: transitionShape roassalShape color equals: lightTheme inkColor.
			self assert: transitionShape roassalShape markerEnd shape paint equals: lightTheme inkColor.
			self assert: transitionShape ownedElements first roassalShape color equals: lightTheme textColor.
			self assert: loopShape roassalShape color equals: lightTheme inkColor.
			self assert: loopShape roassalShape markerEnd shape paint equals: lightTheme inkColor.

			secondSelectable := secondStateShape roassalShape propertyAt: OPRSSelectable.
			transitionSelectable := transitionShape roassalShape propertyAt: OPRSSelectable.
			secondSelectable announceHighlight: secondStateShape roassalShape source: canvas.
			transitionSelectable announceHighlight: transitionShape roassalShape source: canvas ].

	OPDiagramTheme use: darkTheme during: [
			diagram updateRenderFromTheme.

			self assert: firstStateShape roassalShape color equals: darkTheme surfaceColor.
			self assert: firstStateShape roassalShape borderColor equals: darkTheme inkColor.
			self assert: firstStateShape attachedShapes first color equals: darkTheme textColor.

			self assert: secondStateShape roassalShape color equals: darkTheme surfaceColor.
			self assert: secondStateShape roassalShape borderColor equals: darkTheme selectionColor.
			self assert: secondStateShape attachedShapes first color equals: darkTheme textColor.

			self assert: transitionShape roassalShape color equals: darkTheme selectionColor.
			self assert: transitionShape roassalShape markerEnd shape paint equals: darkTheme selectionColor.
			self assert: transitionShape ownedElements first roassalShape color equals: darkTheme textColor.
			self assert: loopShape roassalShape color equals: darkTheme inkColor.
			self assert: loopShape roassalShape markerEnd shape paint equals: darkTheme inkColor.

			secondSelectable announceUnHightlight: secondStateShape roassalShape source: canvas.
			transitionSelectable announceUnHightlight: transitionShape roassalShape source: canvas.

			self assert: secondStateShape roassalShape borderColor equals: darkTheme inkColor.
			self assert: transitionShape roassalShape color equals: darkTheme inkColor.
			self assert: transitionShape roassalShape markerEnd shape paint equals: darkTheme inkColor ].

	OPDiagramTheme use: lightTheme during: [
			diagram updateRenderFromTheme.
			self assert: firstStateShape roassalShape color equals: lightTheme surfaceColor.
			self assert: firstStateShape roassalShape borderColor equals: lightTheme inkColor.
			self assert: firstStateShape attachedShapes first color equals: lightTheme textColor.
			self assert: transitionShape roassalShape color equals: lightTheme inkColor.
			self assert: transitionShape ownedElements first roassalShape color equals: lightTheme textColor ]
]

{ #category : 'tests' }
OPMcThemeTest >> testSimulatorAndPredictedSimulationThemeSubscriptionsOnUnopenedWindowAreWeak [

	| randomSimulator predictedSimulator |
	randomSimulator := OPMcSimulator new.
	predictedSimulator := OPMcPredictedSimulation new.
	[
		{
			randomSimulator.
			predictedSimulator } do: [ :eachSimulator |
				| unopenedWindow subscriptions subscription |
				unopenedWindow := eachSimulator asWindow.
				self assert: unopenedWindow presenter identicalTo: eachSimulator.
				subscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each | each subscriber == eachSimulator ].
				self assert: subscriptions size equals: 1.
				subscription := subscriptions anyOne.
				self assert: subscription class identicalTo: WeakAnnouncementSubscription.
				self assert: subscription announcementClass identicalTo: OPThemeChanged.
				self assert: subscription subscriber identicalTo: eachSimulator.
				self assert: subscription action class identicalTo: WeakMessageSend.
				self assert: subscription action receiver identicalTo: eachSimulator.
				self assert: subscription action selector equals: #refreshTheme ] ] ensure: [
			OPDiagramTheme announcer unsubscribe: randomSimulator.
			OPDiagramTheme announcer unsubscribe: predictedSimulator ]
]

{ #category : 'tests' }
OPMcThemeTest >> testSimulatorHighlightsUseDiagramThemeAndOpenOnPropagatesApplication [

	| lightTheme darkTheme markovChain stateAlpha stateBeta stateGamma project projectController diagramController editor alphaShape gammaShape simulator customApplication window |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	markovChain := OPMc named: 'MC Simulator Theme Test'.
	stateAlpha := OPMcState named: 'a'.
	stateBeta := OPMcState named: 'b'.
	stateGamma := OPMcState named: 'c'.
	markovChain addAll: {
			stateAlpha.
			stateBeta.
			stateGamma.
			(OPMcTransition from: stateAlpha to: stateBeta named: '1.0').
			(OPMcTransition from: stateBeta to: stateGamma named: '1.0') }.
	project := OPProject named: 'MC Simulator Theme Project'.
	project addModel: markovChain.
	projectController := OPProjectController forProject: project.
	diagramController := OPMcController new.
	projectController addDiagramController: diagramController.
	diagramController canvasPresenter: OPHeadlessCanvasPresenter new.
	diagramController diagramElement: (OPOpenPonkDiagram forModelElement: markovChain).
	diagramController model: markovChain.
	diagramController showAllElements.
	customApplication := OPApplication new.
	editor := Mock new.
	editor stub application willReturn: customApplication.
	diagramController editor: editor.
	alphaShape := diagramController roassalShapeForModel: stateAlpha.
	gammaShape := diagramController roassalShapeForModel: stateGamma.

	simulator := OPMcSimulator new.
	window := nil.
	[
		simulator openOn: diagramController.
		window := simulator window.
		self assert: simulator application identicalTo: customApplication.

		OPDiagramTheme use: darkTheme during: [
				diagramController diagramElement updateRenderFromTheme.
				simulator input text: '2'.
				simulator idleInput text: '0'.
				simulator startAction.
				self assert: alphaShape borderColor equals: darkTheme warningColor.

				5 timesRepeat: [ simulator nextAction ].
				self assert: gammaShape borderColor equals: darkTheme successColor ].

		OPDiagramTheme use: lightTheme during: [
				OPDiagramTheme announceThemeChanged.
				self assert: gammaShape borderColor equals: lightTheme successColor ].

		OPDiagramTheme use: darkTheme during: [
				simulator stopAction.
				simulator input text: '2'.
				simulator idleInput text: '0'.
				simulator startAction.
				simulator recognizer input: '2' startingAt: stateGamma for: '0'.
				simulator nextAction.
				self assert: gammaShape borderColor equals: darkTheme errorColor ].

		diagramController diagramElement: OPNoShape instance.
		OPDiagramTheme use: lightTheme during: [ self assert: simulator diagramTheme equals: lightTheme ] ] ensure: [
			diagramController editor: nil.
			(window isNotNil and: [ window isOpen ]) ifTrue: [ window close ] ].

	self
		deny: (OPDiagramTheme announcer subscriptions subscriptions anySatisfy: [ :each | each subscriber == simulator ])
		description: 'Closing OPMcSimulator window must unsubscribe from OPDiagramTheme announcer'
]

{ #category : 'tests' }
OPMcThemeTest >> testVertexAdornmentsUseDiagramThemeAndRefreshLive [

	| lightTheme darkTheme markovChain stateModel project projectController diagramController canvas diagram stateController stateShape selectable |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	markovChain := OPMc named: 'MC Adornment Theme Test'.
	stateModel := OPMcState named: 'S1'.
	markovChain add: stateModel.
	project := OPProject named: 'MC Adornment Theme'.
	project addModel: markovChain.
	projectController := OPProjectController forProject: project.
	diagramController := OPMcController new.
	projectController addDiagramController: diagramController.
	diagramController model: markovChain.
	diagram := OPOpenPonkDiagram forModelElement: markovChain.
	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.
	diagram canvas: canvas.
	diagramController diagramElement: diagram.
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: canvas;
			 yourself).
	stateShape := nil.
	selectable := nil.

	OPDiagramTheme use: lightTheme during: [
			stateController := diagramController showWithoutDependentInDiagramModel: stateModel.
			stateShape := stateController diagramElement.
			selectable := stateShape roassalShape propertyAt: OPRSSelectable.
			selectable announceHighlight: stateShape roassalShape source: canvas.
			self assertAdornmentIcons: (self adornmentIconsFor: stateShape roassalShape in: canvas) haveInkColor: lightTheme inkColor ].

	OPDiagramTheme use: darkTheme during: [
			diagram updateRenderFromTheme.
			self assertAdornmentIcons: (self adornmentIconsFor: stateShape roassalShape in: canvas) haveInkColor: darkTheme inkColor.

			selectable announceUnHightlight: stateShape roassalShape source: canvas.
			self assertEmpty: (self adornmentIconsFor: stateShape roassalShape in: canvas) ].

	OPDiagramTheme use: lightTheme during: [
			selectable announceHighlight: stateShape roassalShape source: canvas.
			self assertAdornmentIcons: (self adornmentIconsFor: stateShape roassalShape in: canvas) haveInkColor: lightTheme inkColor.
			stateShape removeRender.
			self assertEmpty: canvas shapes ]
]
