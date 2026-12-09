<?php

declare(strict_types=1);

namespace Tests\Unit\Modules\LeadManager\Controllers;

use Espo\Core\Api\Request;
use Espo\Core\Exceptions\BadRequest;
use Espo\Modules\LeadManager\Controllers\LeadEventApi;
use Espo\Modules\LeadManager\Services\LeadEventService;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * Each endpoint must validate its payload with its own validator, not the call validator.
 */
final class LeadEventApiTest extends TestCase
{
    /**
     * @return iterable<string, array{string, string, object}>
     */
    public static function validPayloads(): iterable
    {
        yield 'call' => ['postActionLogCall', 'logCall', (object) ['id' => 'l1', 'outcome' => 'called']];
        yield 'intro attended' => [
            'postActionLogIntroMeeting',
            'logIntroMeeting',
            (object) ['id' => 'l1', 'outcome' => 'attended'],
        ];
        yield 'intro attended with next booking' => [
            'postActionLogIntroMeeting',
            'logIntroMeeting',
            (object) [
                'id' => 'l1',
                'outcome' => 'attended',
                'nextBooking' => (object) ['calendarId' => 'kickstart', 'selectedDate' => '2026-12-12', 'selectedTime' => '10:00'],
            ],
        ];
        yield 'kickstart' => ['postActionLogKickstart', 'logKickstart', (object) ['id' => 'l1', 'outcome' => 'became_client']];
        yield 'kickstart follow-up' => [
            'postActionLogKickstartFollowUp',
            'logKickstartFollowUp',
            (object) ['id' => 'l1', 'outcome' => 'became_client'],
        ];
        yield 'royalty' => ['postActionLogRoyalty', 'logRoyalty', (object) ['id' => 'l1', 'outcome' => 'no_show']];
        yield 'royalty follow-up' => [
            'postActionLogRoyaltyFollowUp',
            'logRoyaltyFollowUp',
            (object) ['id' => 'l1', 'outcome' => 'not_converted'],
        ];
        yield 'book kickstart' => [
            'postActionBookKickstart',
            'bookKickstart',
            (object) ['id' => 'l1', 'calendarId' => 'c1', 'selectedDate' => '2026-12-12', 'selectedTime' => '10:00'],
        ];
        yield 'book royalty' => [
            'postActionBookRoyalty',
            'bookRoyalty',
            (object) ['id' => 'l1', 'calendarId' => 'c1', 'selectedDate' => '2026-12-12', 'selectedTime' => '10:00'],
        ];
        yield 'message sent' => ['postActionLogMessageSent', 'logMessageSent', (object) ['id' => 'l1']];
    }

    #[DataProvider('validPayloads')]
    public function testEndpointAcceptsItsOwnOutcomes(string $action, string $serviceMethod, object $payload): void
    {
        $service = $this->createMock(LeadEventService::class);
        $service->expects($this->once())->method($serviceMethod)->willReturn([]);

        $result = (new LeadEventApi($service))->$action($this->request($payload));

        $this->assertTrue($result['success']);
    }

    public function testIntroRejectsCallOutcome(): void
    {
        $service = $this->createMock(LeadEventService::class);
        $service->expects($this->never())->method('logIntroMeeting');

        $this->expectException(BadRequest::class);
        $this->expectExceptionMessage('Invalid intro meeting outcome.');

        (new LeadEventApi($service))->postActionLogIntroMeeting(
            $this->request((object) ['id' => 'l1', 'outcome' => 'called']),
        );
    }

    public function testMessageSentRequiresLeadId(): void
    {
        $service = $this->createMock(LeadEventService::class);
        $service->expects($this->never())->method('logMessageSent');

        $this->expectException(BadRequest::class);

        (new LeadEventApi($service))->postActionLogMessageSent($this->request((object) []));
    }

    private function request(object $payload): Request
    {
        $request = $this->createStub(Request::class);
        $request->method('getParsedBody')->willReturn($payload);

        return $request;
    }
}
