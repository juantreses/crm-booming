<?php

namespace Espo\Modules\LeadManager\Controllers;

use Espo\Core\Api\Request;
use Espo\Core\Exceptions\BadRequest;
use Espo\Core\Exceptions\Conflict;
use Espo\Core\Exceptions\Forbidden;
use Espo\Core\Exceptions\NotFound;
use Espo\Modules\LeadManager\Services\LeadEventService;
use Espo\Modules\LeadManager\Validators\LeadDataValidator;
use Espo\Modules\LeadManager\Validators\LogCallValidator;
use Espo\Modules\LeadManager\Validators\LogIntroMeetingValidator;
use Espo\Modules\LeadManager\Validators\LogKickstartBookingValidator;
use Espo\Modules\LeadManager\Validators\LogKickstartValidator;
use Espo\Modules\LeadManager\Validators\LogMessageOutcomeValidator;

readonly class LeadEventApi
{
    public function __construct(
        private LeadEventService $leadEventService,
    ) {
    }

    public function postActionLogCall(Request $request): array
    {
        $data = $this->validateData($request, new LogCallValidator());
        try {
            $result = $this->leadEventService->logCall($data);

            return [
                'success' => true,
                'message' => 'Call logged successfully',
                'data' => $result,
            ];
        } catch (Conflict) {
            throw new BadRequest("Helaas, dit tijdstip is zojuist volgeboekt. Kies een ander moment.");
        } catch (BadRequest $e) {
            // Re-throw BadRequest exceptions as-is (Validation errors)
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Log Call Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'outcome' => $data->outcome ?? null,
                'eventDate' => $data->callDateTime ?? null,
                'callAgainDateTime' => $data->callAgainDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log call: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogKickstart(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartValidator());

        try {
            $result = $this->leadEventService->logKickstart($data);

            return [
                'success' => true,
                'message' => 'Kickstart logged successfully',
                'data' => $result,
            ];
        } catch (BadRequest $e) {
            // Re-throw BadRequest exceptions as-is
            throw $e;
        } catch (\Exception $e) {
            $GLOBALS['log']->error('Lead Log Kickstart Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'outcome' => $data->outcome ?? null,
                'eventDate' => $data->kickstartDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log kickstart: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogMessageSent(Request $request): array
    {
        $data = $this->validateData($request, null);

        try {
            $result = $this->leadEventService->logMessageSent($data);

            return [
                'success' => true,
                'message' => 'Message sent logged successfully',
                'data' => $result,
            ];
        } catch (BadRequest $e) {
            // Re-throw BadRequest exceptions as-is
            throw $e;
        } catch (\Exception $e) {
            $GLOBALS['log']->error('Lead Log Message Sent Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log message sent: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogMessageOutcome(Request $request): array
    {
        $data = $this->validateData($request, new LogMessageOutcomeValidator());
        try {
            $result = $this->leadEventService->logMessageOutcome($data);

            return [
                'success' => true,
                'message' => 'Message outcome logged successfully',
                'data' => $result,
            ];
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Exception $e) {
            $GLOBALS['log']->error('Lead Log Message Outcome Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'outcome' => $data->outcome ?? null,
                'callAgainDateTime' => $data->callAgainDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log message outcome: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogKickstartFollowUp(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartValidator());

        try {
            $result = $this->leadEventService->logKickstartFollowUp($data);

            return [
                'success' => true,
                'message' => 'Follow-up logged successfully',
                'data' => $result,
            ];
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Exception $e) {
            $GLOBALS['log']->error('Lead Log Kickstart Follow Up Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'callAgainDateTime' => $data->callAgainDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log kickstart follow up: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogIntroMeeting(Request $request): array
    {
        $data = $this->validateData($request, new LogIntroMeetingValidator());

        try {
            $result = $this->leadEventService->logIntroMeeting($data);

            return [
                'success' => true,
                'message' => 'Intro meeting logged successfully',
                'data' => $result,
            ];
        } catch (Conflict) {
            throw new BadRequest("Helaas, dit tijdstip is zojuist volgeboekt. Kies een ander moment.");
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Log Intro Meeting Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'outcome' => $data->outcome ?? null,
                'eventDate' => $data->introDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log intro meeting: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionBookKickstart(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartBookingValidator());

        try {
            $result = $this->leadEventService->bookKickstart($data);

            return [
                'success' => true,
                'message' => 'Kickstart booked successfully',
                'data' => $result,
            ];
        } catch (Conflict) {
            throw new BadRequest("Helaas, dit tijdstip is zojuist volgeboekt. Kies een ander moment.");
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Book Kickstart Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'eventDate' => $data->eventDate ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to book kickstart: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogRoyalty(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartValidator('RI'));

        try {
            $result = $this->leadEventService->logRoyalty($data);

            return [
                'success' => true,
                'message' => 'Royalty logged successfully',
                'data' => $result,
            ];
        } catch (Conflict) {
            throw new BadRequest("Helaas, dit tijdstip is zojuist volgeboekt. Kies een ander moment.");
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Log Royalty Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'outcome' => $data->outcome ?? null,
                'eventDate' => $data->kickstartDateTime ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log royalty: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionLogRoyaltyFollowUp(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartValidator('RI'));

        try {
            $result = $this->leadEventService->logRoyaltyFollowUp($data);

            return [
                'success' => true,
                'message' => 'Follow-up logged successfully',
                'data' => $result,
            ];
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Log Royalty Follow Up Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to log royalty follow up: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionBookRoyalty(Request $request): array
    {
        $data = $this->validateData($request, new LogKickstartBookingValidator());

        try {
            $result = $this->leadEventService->bookRoyalty($data);

            return [
                'success' => true,
                'message' => 'Royalty booked successfully',
                'data' => $result,
            ];
        } catch (Conflict) {
            throw new BadRequest("Helaas, dit tijdstip is zojuist volgeboekt. Kies een ander moment.");
        } catch (BadRequest $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Book Royalty Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'eventDate' => $data->eventDate ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to book royalty: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    public function postActionResetLead(Request $request): array
    {
        $data = $request->getParsedBody();

        try {
            if (!isset($data->id)) {
                throw new BadRequest('Lead ID is required');
            }

            $result = $this->leadEventService->resetLead($data);

            return [
                'success' => true,
                'message' => 'Lead reset successfully',
                'data' => $result,
            ];
        } catch (BadRequest | Forbidden | NotFound $e) {
            throw $e;
        } catch (\Throwable $e) {
            $GLOBALS['log']->error('Lead Reset Error: ' . $e->getMessage(), [
                'leadId' => $data->id ?? null,
                'trace' => $e->getTraceAsString(),
            ]);
            throw new BadRequest('Failed to reset lead: ' . $e->getMessage(), $e->getCode(), $e);
        }
    }

    private function validateData(Request $request, ?LeadDataValidator $validator): \stdClass
    {
        $data = $request->getParsedBody();

        if ($validator instanceof LeadDataValidator) {
            $validator->validate($data);
        } elseif (empty($data->id)) {
            throw new BadRequest('Lead ID is required.');
        }

        return $data;
    }
}
